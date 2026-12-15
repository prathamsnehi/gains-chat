import { appendFileSync } from 'node:fs';
import { baseline, checkVersion, project, projectVersion } from './version.mjs';
import { api, checkPR, checks, gh, git, previous, repo, shaPattern } from './github.mjs';

const { RELEASE_SHA: sha, PR, MODE, GITHUB_SHA } = process.env;
if (!shaPattern.test(sha)) throw Error('Invalid candidate SHA');
if (MODE === 'rollback') {
  if (previous() !== sha) throw Error('Rollback target changed');
} else {
  if (!/^[0-9]+$/.test(PR)) throw Error('Missing PR number');
  const verify = () => checkPR(api('pulls/' + PR), sha);
  verify();
  // Only the trusted version of the CI definition can satisfy the release gate.
  if (git('diff', '--name-only', GITHUB_SHA, sha, '--', '.github/workflows/test.yml')) {
    throw Error('Update the branch with the reviewed main test workflow first');
  }
  await checks(sha);
  verify();
}
const candidate = projectVersion(git('show', sha + ':' + project));
if (MODE !== 'rollback') checkVersion(baseline(), sha, candidate, process.env.MAJOR_VERSION);
appendFileSync(process.env.GITHUB_OUTPUT, 'version=' + candidate + '\n');

const tag = 'refs/tags/testflight-' + sha;
const existing = api('git/matching-refs/' + tag.slice(5)).find(r => r.ref === tag);
if (existing) {
  if (existing.object.sha !== sha) throw Error('Tag mismatch');
} else {
  if (MODE === 'rollback') throw Error('Missing previous release tag');
  gh('api', '-X', 'POST', 'repos/' + repo + '/git/refs', '-f', 'ref=' + tag, '-f', 'sha=' + sha);
}
