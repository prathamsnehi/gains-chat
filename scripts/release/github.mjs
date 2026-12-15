import { execFileSync } from 'node:child_process';
import { setTimeout as sleep } from 'node:timers/promises';

export const repo = 'prathamsnehi/gains-chat';
export const shaPattern = /^[a-f0-9]{40}$/;
export const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).trim();
export const gh = (...args) => execFileSync('gh', args, { encoding: 'utf8' }).trim();
export const api = path => JSON.parse(gh('api', 'repos/' + repo + (path ? '/' + path : '')));

export function checkPR(pr, sha) {
  if (pr.state !== 'open' || pr.head.repo?.full_name !== repo || pr.head.sha !== sha ||
      pr.base.ref !== 'main' || pr.head.ref === 'main') {
    throw Error('Expected the current head of an open in-repository PR into main');
  }
}

export async function checks(sha) {
  if (!shaPattern.test(sha)) throw Error('Invalid commit');
  for (let n = 0; n < 180; n++) {
    const { workflow_runs: [run] } = api('actions/workflows/test.yml/runs?event=push&head_sha=' + sha);
    if (run?.status === 'completed') {
      const { jobs } = api('actions/runs/' + run.id + '/jobs');
      if (run.conclusion !== 'success' || !['ios', 'functions', 'gains-core'].every(name =>
        jobs.some(j => j.name === name && j.conclusion === 'success'))) {
        throw Error('Required tests failed or missing: ' + run.html_url);
      }
      return;
    }
    if (n % 4 === 0) console.log('Waiting for tests on ' + sha);
    await sleep(15000);
  }
  throw Error('Timed out waiting for the push tests');
}

export function rollbackTarget(runs) {
  const ready = runs.filter(r => r.conclusion === 'success' && r.head_branch === 'main')
    .map(r => r.display_title.match(/^TestFlight (?:release|retry|rollback) ([a-f0-9]{40})$/)?.[1])
    .filter(Boolean);
  const previous = ready.find(sha => sha !== ready[0]);
  if (!previous) throw Error('No previous successful beta available');
  return previous;
}

export function previous() {
  const path = 'actions/workflows/testflight.yml/runs?event=workflow_dispatch&branch=main&status=success&per_page=100';
  return rollbackTarget(api(path).workflow_runs);
}
