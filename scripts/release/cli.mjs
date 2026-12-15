import { prepareVersion } from './version.mjs';
import { api, checkPR, checks, gh, git, previous, repo } from './github.mjs';
import { execFileSync } from 'node:child_process';
import { setTimeout as sleep } from 'node:timers/promises';

function doctor() {
  const problems = [];
  const check = (ok, message) => { if (!ok) problems.push(message); };
  check(api('').permissions.push, 'GitHub write access');
  const path = 'environments/testflight/';
  const policies = api(path + 'deployment-branch-policies').branch_policies;
  check(policies.length === 1 && policies[0].type === 'branch' && policies[0].name === 'main',
    'main-only testflight environment');
  const secrets = api(path + 'secrets').secrets;
  for (const name of ['ASC_KEY_ID', 'ASC_ISSUER_ID', 'ASC_PRIVATE_KEY']) {
    check(secrets.some(s => s.name === name), name);
  }
  check(api(path + 'variables').variables.some(v => v.name === 'BETA_READY' && v.value === 'true'),
    'BETA_READY after Firebase, CloudKit backup/schema and Apple setup');
  check(api('actions/workflows').workflows.some(w =>
    w.path === '.github/workflows/testflight.yml' && w.state === 'active'), 'release workflow on main');
  if (problems.length) throw Error('Missing: ' + problems.join(', ') + '. See docs/release.md');
  console.log('GitHub prerequisites present. Apple and Firebase are checked during delivery.');
}

function runs() {
  return api('actions/workflows/testflight.yml/runs?branch=main&event=workflow_dispatch&per_page=100').workflow_runs;
}

async function watch(run) {
  console.log(run.html_url);
  if (run.status !== 'completed') {
    execFileSync('gh', ['run', 'watch', String(run.id), '-R', repo, '--interval', '30', '--compact', '--exit-status'],
      { stdio: 'inherit' });
  }
  const completed = api('actions/runs/' + run.id);
  if (completed.conclusion !== 'success') throw Error('Release ' + completed.conclusion + ' · ' + run.html_url);
  const log = gh('run', 'view', String(run.id), '-R', repo, '--log');
  const result = log.match(/Gains Chat [^\n]+ready for Personal in TestFlight · [a-f0-9]{40}/);
  if (!result) throw Error('Read the release summary at ' + run.html_url);
  console.log(result[0]);
}

async function main(mode = 'release', flag, value, ...extra) {
  if (mode === 'version') {
    if (!flag || value !== undefined) throw Error('Usage: scripts/testflight version patch|minor|X.0.0');
    return prepareVersion(flag);
  }
  const major = flag === '--major' && ['release', 'retry'].includes(mode) && /^[1-9]\d*\.0\.0$/.test(value);
  if (extra.length || (flag !== undefined && !major)) throw Error('Usage: scripts/testflight release [--major X.0.0]');
  if (mode === 'doctor') return doctor();
  if (mode === 'status') {
    const [run] = runs();
    if (!run) throw Error('No releases yet');
    console.log(run.display_title, run.status, run.html_url);
    if (run.status === 'completed') await watch(run);
    return;
  }
  if (!['release', 'retry', 'rollback'].includes(mode)) throw Error('Usage: scripts/testflight [version patch|minor|X.0.0 | release | doctor | status | retry | rollback]');
  let sha = git('rev-parse', 'HEAD');
  let pr = '';
  if (mode === 'rollback') {
    sha = previous();
  } else {
    const branch = git('branch', '--show-current');
    if (!branch || branch === 'main' || git('status', '--porcelain') ||
        !git('ls-remote', 'https://github.com/' + repo + '.git', 'refs/heads/' + branch).startsWith(sha + '\t')) {
      throw Error('Push a clean feature branch to ' + repo + ' first');
    }
    const [open] = api('pulls?state=open&base=main&head=' + encodeURIComponent(repo.split('/')[0] + ':' + branch));
    const url = open?.html_url || gh('pr', 'create', '-R', repo, '--head', branch, '--base', 'main', '--draft', '--fill');
    console.log(url);
    pr = String(open?.number || url.split('/').pop());
    await checks(sha);
    checkPR(api('pulls/' + pr), sha);
  }
  const before = runs();
  const active = before.find(r => r.status !== 'completed');
  if (active) {
    if (active.display_title.endsWith(' ' + sha)) return watch(active);
    throw Error('Another beta is running: ' + active.html_url);
  }
  const output = gh('workflow', 'run', 'testflight.yml', '-R', repo, '--ref', 'main',
    '-f', 'sha=' + sha, '-f', 'pr=' + pr, '-f', 'mode=' + mode, ...(major ? ['-f', 'major_version=' + value] : []));
  console.log(output);
  for (let n = 0; n < 30; n++) {
    await sleep(2000);
    const run = runs().find(r => r.display_title === 'TestFlight ' + mode + ' ' + sha &&
      !before.some(b => b.id === r.id));
    if (run) return watch(run);
  }
  throw Error('Dispatch accepted. Check scripts/testflight status before retrying.');
}

main(...process.argv.slice(2)).catch(error => { console.error(error.message); process.exitCode = 1; });
