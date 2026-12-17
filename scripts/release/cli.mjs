import { execFileSync } from 'node:child_process';
import { setTimeout as sleep } from 'node:timers/promises';
import { api, checkPR, gh, git, initial, receipts, repo } from './github.mjs';
import { baseline, prepareVersion } from './version.mjs';
import { appPaths, changed, chatPaths, planBeta } from './gate.mjs';

const owner = repo.split('/')[0];
const head = branch => api('git/ref/heads/' + branch).object.sha;
const fetchHistory = () => git('fetch', 'origin', 'beta', 'main', '--tags');
const open = (base, branch) => api('pulls?state=open&base=' + base + '&head=' +
  encodeURIComponent(owner + ':' + branch))[0];
const stream = (...args) => execFileSync('gh', args, { stdio: 'inherit' });

function doctor() {
  if (apiUser() !== owner) throw Error('Release access requires the repository owner');
  for (const [env, branch, variable] of [['testflight', 'beta', 'BETA_READY'], ['production-chat', 'main', 'CHAT_READY']]) {
    const path = 'environments/' + env + '/';
    const policies = api(path + 'deployment-branch-policies').branch_policies;
    if (policies.length !== 1 || policies[0].type !== 'branch' || policies[0].name !== branch ||
        api(path + 'variables/' + variable).value !== 'true') throw Error('Check environment ' + env);
    const rules = api('rules/branches/' + branch);
    for (const type of ['pull_request', 'required_status_checks', 'deletion', 'non_fast_forward']) {
      if (!rules.some(r => r.type === type)) throw Error('Missing ' + type + ' on ' + branch);
    }
  }
  const secrets = api('environments/testflight/secrets').secrets;
  for (const name of ['ASC_KEY_ID', 'ASC_ISSUER_ID', 'ASC_PRIVATE_KEY']) {
    if (!secrets.some(s => s.name === name)) throw Error('Missing ' + name);
  }
  console.log('GitHub branch and environment checks passed. Cloud credentials are verified during deployment.');
}

function apiUser() {
  return gh('api', 'user', '--jq', '.login');
}

function betaRun(sha) {
  return api('actions/workflows/testflight.yml/runs?branch=beta&event=push&per_page=5&head_sha=' + sha).workflow_runs[0];
}

async function watch(sha, mode) {
  let run = betaRun(sha);
  for (let n = 0; !run && mode === 'watch' && n < 30; n++) {
    await sleep(2000);
    run = betaRun(sha);
  }
  if (!run) throw Error('No automatic release found for beta ' + sha);
  console.log(run.html_url, run.conclusion || run.status);
  if (mode === 'retry' && run.status === 'completed' && run.conclusion !== 'success') {
    if (sha !== head('beta')) throw Error('Cannot retry an outdated beta');
    gh('run', 'rerun', String(run.id), '-R', repo);
    const attempt = run.run_attempt;
    for (let n = 0; run.run_attempt === attempt && n < 30; n++) {
      await sleep(2000);
      run = api('actions/runs/' + run.id);
    }
    if (run.run_attempt === attempt) throw Error('Retry queued. Check status before retrying again.');
  }
  if (run.status !== 'completed') {
    if (mode === 'status') return;
    stream('run', 'watch', String(run.id), '-R', repo, '--interval', '30', '--compact', '--exit-status');
  } else if (run.conclusion !== 'success') throw Error('Inspect failed beta before retrying');
  fetchHistory();
  if (receipts('beta', sha)[0]?.sha !== sha) throw Error('Missing verified beta snapshot');
  const app = baseline(sha);
  console.log('Verified beta ' + sha);
  console.log((app.sha === sha ? 'Delivered to Personal TestFlight ' : 'No new app build. Personal TestFlight remains ') +
    app.version + ' (' + app.build + ') from ' + app.sha);
}

async function ship() {
  const branch = git('branch', '--show-current');
  const sha = git('rev-parse', 'HEAD');
  if (apiUser() !== owner || !branch.startsWith('feat/') || git('status', '--porcelain') || head(branch) !== sha) {
    throw Error('Push a clean owner feature branch (feat/...) first');
  }
  fetchHistory();
  git('merge-base', '--is-ancestor', 'origin/beta', sha);
  console.log(planBeta(sha));
  const existing = open('beta', branch);
  const url = existing?.html_url || gh('pr', 'create', '-R', repo, '--head', branch, '--base', 'beta', '--draft', '--fill');
  console.log(url);
  const number = String(existing?.number || url.split('/').pop());
  const pr = api('pulls/' + number);
  checkPR(pr, sha);
  if (pr.draft) gh('pr', 'ready', number, '-R', repo);
  for (let i = 0; i < 30; i++) {
    const checks = JSON.parse(gh('pr', 'view', number, '-R', repo, '--json', 'statusCheckRollup')).statusCheckRollup;
    if (['ios', 'functions', 'gains-core'].every(name => checks.some(c => c.name === name))) break;
    await sleep(3000);
  }
  stream('pr', 'checks', number, '-R', repo, '--watch', '--interval', '30', '--fail-fast');
  checkPR(api('pulls/' + number), sha);
  // Use the owner's authenticated CLI. The Actions token would suppress the beta push event.
  gh('pr', 'merge', number, '-R', repo, '--squash', '--match-head-commit', sha,
    '--subject', git('log', '-1', '--format=%s'), '--body', '');
  const merged = api('pulls/' + number);
  if (!merged.merged || merged.base.ref !== 'beta') throw Error('Beta merge was not confirmed');
  await watch(merged.merge_commit_sha, 'watch');
}

function promote() {
  fetchHistory();
  const sha = git('rev-parse', 'origin/beta');
  const main = git('rev-parse', 'origin/main');
  if (receipts('beta', sha)[0]?.sha !== sha) throw Error('Wait for the current beta to be verified');
  const branch = 'promote/' + sha;
  const existing = open('main', branch);
  if (existing) return console.log(existing.html_url);
  if (!changed(main, sha, ['.'])) throw Error('main already contains this snapshot');
  const app = baseline(sha);
  const version = app.version + ' (' + app.build + ')';
  const last = receipts('production', main)[0];
  const chat = !last ? 'First production chat sync' :
    changed(last.sha, sha, chatPaths) ? 'Update production chat' : 'No production chat changes';
  const run = betaRun(sha);
  if (run?.conclusion !== 'success') throw Error('Missing successful beta run');
  // Parent the snapshot on main so GitHub can squash promotions without accumulating old diffs.
  const title = 'chore: promote Gains Chat ' + app.version;
  const snapshot = git('commit-tree', sha + '^{tree}', '-p', main, '-m', title);
  git('push', 'origin', snapshot + ':refs/heads/' + branch);
  const summary = git('diff', '--stat', '--stat-count=10', main, sha);
  const body = [
    'Owner merge only. ' + chat + ' on merge. App Store upload remains manual.',
    'Verified beta `' + sha + '` · [Passing checks and delivery](' + run.html_url + ')',
    'Personal TestFlight ' + version + ' from `' + app.sha + '`.',
    'Changed files', '```\n' + summary + '\n```'
  ].join('\n\n');
  console.log(gh('pr', 'create', '-R', repo, '--base', 'main', '--head', branch, '--title', title, '--body', body));
}

function rollback() {
  fetchHistory();
  const tip = git('rev-parse', 'origin/beta');
  const previous = [...receipts('app', tip), initial][1];
  if (!previous || git('status', '--porcelain')) throw Error('Need a clean checkout and an earlier verified app');
  git('switch', '-c', 'feat/recover-' + tip.slice(0, 10), '--no-track', tip);
  git('restore', '--source=' + previous.sha, '--staged', '--worktree', '--', ...appPaths, 'functions');
  prepareVersion('patch');
  console.log('Restored previous app and function sources on a new branch. Review, test, commit and push the recovery patch.');
}

async function main(command = 'release', arg, ...extra) {
  if (command === 'version' && arg && !extra.length) return prepareVersion(arg);
  if (!arg && command === 'doctor') return doctor();
  if (!arg && command === 'promote') return promote();
  if (!arg && command === 'rollback') return rollback();
  if (!arg && command === 'release') return ship();
  if (!arg && ['watch', 'status', 'retry'].includes(command)) return watch(head('beta'), command);
  throw Error('Use scripts/testflight [version patch|minor|X.0.0 | watch | status | retry | doctor | promote | rollback]');
}

main(...process.argv.slice(2)).catch(e => { console.error(e.message); process.exitCode = 1; });
