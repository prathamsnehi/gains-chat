import assert from 'node:assert/strict';
import test from 'node:test';
import { testedRun } from './checks.mjs';
import { repo } from './github.mjs';

const squash = 'a'.repeat(40);
const head = 'b'.repeat(40);
const tree = 'c'.repeat(40);

function fixture() {
  const pr = {
    number: 7, merged_at: '2026-12-17', merge_commit_sha: squash, base: { ref: 'beta' },
    head: { repo: { full_name: repo }, sha: head }, user: { login: repo.split('/')[0] }
  };
  const run = {
    id: 123, head_sha: head, head_repository: { full_name: repo }, path: '.github/workflows/test.yml',
    event: 'pull_request', status: 'completed', conclusion: 'success'
  };
  const jobs = ['ios', 'functions', 'gains-core', 'beta-pr-7-tree-' + tree]
    .map(name => ({ name, conclusion: 'success' }));
  const responses = {
    ['commits/' + squash + '/pulls']: [pr],
    ['actions/workflows/test.yml/runs?event=pull_request&head_sha=' + head]: { workflow_runs: [run] },
    'actions/runs/123/jobs': { jobs }
  };
  return { pr, run, jobs, read: path => responses[path] };
}

test('a squash merge can reuse the exact PR checkout despite different commit IDs', () => {
  const { read } = fixture();
  assert.equal(testedRun(squash, tree, read), 123);
  assert.equal(testedRun(squash, head, read), undefined);
});

test('require the merged owner PR, its successful workflow and every check', () => {
  for (const change of [
    f => f.pr.merged_at = null,
    f => f.pr.merge_commit_sha = head,
    f => f.pr.base.ref = 'main',
    f => f.pr.head.repo = null,
    f => f.pr.user.login = 'other',
    f => f.pr.number++,
    f => f.run.head_sha = squash,
    f => f.run.head_repository.full_name = 'other/fork',
    f => f.run.path = '.github/workflows/other.yml',
    f => f.run.event = 'push',
    f => f.run.status = 'in_progress',
    f => f.run.conclusion = 'cancelled',
    f => f.jobs.pop(),
    f => f.jobs[0].conclusion = 'failure',
    f => f.jobs[1].conclusion = 'skipped',
    f => f.jobs.splice(2, 1)
  ]) {
    const f = fixture();
    change(f);
    assert.equal(testedRun(squash, tree, f.read), undefined, String(change));
  }
});
