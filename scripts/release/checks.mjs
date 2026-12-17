import { appendFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { api, git, repo, shaPattern } from './github.mjs';

// A PR tests GitHub's temporary merge commit. A squash merge changes its SHA,
// so compare the tree from that checkout, not the feature branch's HEAD.
export function testedRun(sha, tree, read = api) {
  const pr = read('commits/' + sha + '/pulls').find(p =>
    p.merged_at && p.merge_commit_sha === sha && p.base.ref === 'beta' &&
    p.head.repo?.full_name === repo && p.user.login === repo.split('/')[0]);
  if (!pr || !shaPattern.test(pr.head.sha)) return;

  const { workflow_runs: runs } = read('actions/workflows/test.yml/runs?event=pull_request&head_sha=' + pr.head.sha);
  const run = runs.find(r => r.head_sha === pr.head.sha && r.head_repository?.full_name === repo &&
    r.event === 'pull_request' && r.path === '.github/workflows/test.yml');
  if (run?.status !== 'completed' || run.conclusion !== 'success') return;

  const { jobs } = read('actions/runs/' + run.id + '/jobs');
  const required = ['ios', 'functions', 'gains-core', 'beta-pr-' + pr.number + '-tree-' + tree];
  if (required.every(name => jobs.some(j => j.name === name && j.conclusion === 'success'))) return run.id;
}

function main() {
  const sha = process.env.GITHUB_SHA;
  if (!shaPattern.test(sha) || git('rev-parse', 'HEAD') !== sha) throw Error('Checkout mismatch');
  const tree = git('rev-parse', 'HEAD^{tree}');
  let run;
  try {
    run = testedRun(sha, tree);
  } catch {
    console.warn('Could not verify PR checks through GitHub.');
  }
  console.log(run ? 'Reusing PR checks from run ' + run + ' for tree ' + tree : 'Running full beta checks for tree ' + tree);
  appendFileSync(process.env.GITHUB_OUTPUT, 'reuse=' + Boolean(run) + '\n');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main();
