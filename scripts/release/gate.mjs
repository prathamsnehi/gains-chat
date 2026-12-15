import { appendFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { baseline, checkVersion, majorFile, project, projectVersion } from './version.mjs';
import { api, git, initial, pin, receipts, repo, shaPattern } from './github.mjs';

export const appPaths = ['ios/GainsChat', 'ios/GainsChat.xcodeproj', 'ios/GainsCore/Sources', 'ios/GainsCore/Package.swift'];
export const chatPaths = ['functions', ':(glob,exclude)functions/**/*.test.js', ':(glob,exclude)functions/**/*.md'];
export const changed = (base, sha, paths) =>
  Boolean(git('diff', '--name-only', '--no-renames', base, sha, '--', ...paths));

export function planBeta(sha) {
  const base = baseline(sha);
  const last = receipts('beta', sha)[0] ?? initial;
  const version = projectVersion(git('show', sha + ':' + project));
  const app = changed(base.sha, sha, appPaths);
  const backend = changed(last.sha, sha, chatPaths);
  if (app) {
    const major = changed(base.sha, sha, [majorFile]) ? git('show', sha + ':' + majorFile) : '';
    checkVersion(base, sha, version, major);
  }
  return { app, backend, version };
}

export function verifyPromotion(branch, sha) {
  const target = branch.match(/^promote\/([a-f0-9]{40})$/)?.[1];
  if (!target || git('rev-parse', 'refs/tags/verified-beta-' + target) !== target ||
      git('rev-parse', target + '^{tree}') !== git('rev-parse', sha + '^{tree}')) {
    throw Error('Promote the exact contents of a verified beta snapshot');
  }
  return target;
}

export function productionPlan(sha) {
  const owner = repo.split('/')[0];
  const pr = api('commits/' + sha + '/pulls').find(p => p.base.ref === 'main' && p.merged_at &&
    p.merge_commit_sha === sha && p.head.repo?.full_name === repo);
  if (!pr || api('pulls/' + pr.number).merged_by?.login !== owner) throw Error('Owner promotion required');
  verifyPromotion(pr.head.ref, sha);
  const last = receipts('production', sha)[0];
  return { backend: !last || changed(last.sha, sha, chatPaths) };
}

function main(command) {
  const { GITHUB_SHA: sha, GITHUB_REF: ref, GITHUB_BASE_REF: base, GITHUB_HEAD_REF: head,
    GITHUB_OUTPUT: output, GITHUB_EVENT_NAME: event, GITHUB_ACTOR: actor } = process.env;
  if (!shaPattern.test(sha) || git('rev-parse', 'HEAD') !== sha) throw Error('Checkout mismatch');
  if (command === 'pr' && event === 'pull_request') {
    if (base === 'main') verifyPromotion(head, sha);
    if (base === 'beta') console.log(planBeta(sha));
    return;
  }
  const branch = ref === 'refs/heads/beta' ? 'beta' : ref === 'refs/heads/main' ? 'main' : '';
  if (!branch || event !== 'push' || actor !== repo.split('/')[0] ||
      (command === 'plan' && api('git/ref/heads/' + branch).object.sha !== sha)) {
    throw Error('Only the current protected branch head may deploy');
  }
  if (command === 'record') {
    if (branch === 'beta' && process.env.APP === 'true') {
      if (!/^\d+$/.test(process.env.BUILD)) throw Error('Missing verified Apple build number');
      pin('verified-app-' + sha + '-' + process.env.BUILD, sha);
    }
    pin('verified-' + (branch === 'beta' ? 'beta' : 'production') + '-' + sha, sha);
    return;
  }
  if (command !== 'plan') throw Error('Unknown release step');
  const plan = branch === 'beta' ? planBeta(sha) : productionPlan(sha);
  if (plan.app) pin('testflight-' + sha, sha);
  console.log(plan);
  for (const [key, value] of Object.entries(plan)) appendFileSync(output, key + '=' + value + '\n');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) main(process.argv[2]);
