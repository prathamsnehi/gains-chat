import assert from 'node:assert/strict';
import test from 'node:test';
import { generateKeyPairSync, verify } from 'node:crypto';
import { canReuse, readyVersion, token, verifyCommit, verifyWorkflow, versionForRun } from './apple.mjs';
import { checkPR, repo, rollbackTarget } from './github.mjs';

const sha = 'a'.repeat(40);
const old = 'b'.repeat(40);

test('a release is bound to an open, same-repository PR at its tested head', () => {
  const pr = { state: 'open', base: { ref: 'main' }, head: { ref: 'feature', sha, repo: { full_name: repo } } };
  checkPR(pr, sha);
  assert.throws(() => checkPR(pr, old));
  assert.throws(() => checkPR({ ...pr, state: 'closed' }, sha));
  pr.head.repo.full_name = 'someone/fork';
  assert.throws(() => checkPR(pr, sha));
});

test('rollback targets the previous distinct successful main dispatch', () => {
  const run = s => ({ display_title: 'TestFlight release ' + s, head_branch: 'main', conclusion: 'success' });
  assert.equal(rollbackTarget([run(sha), run(sha), { ...run(sha), conclusion: 'failure' }, run(old)]), old);
  assert.throws(() => rollbackTarget([run(sha), { ...run(old), head_branch: 'feature' }]));
});

test('reject a public distribution workflow or an automatic release trigger', () => {
  const action = { actionType: 'ARCHIVE', scheme: 'GainsChatBeta', buildDistributionAudience: 'INTERNAL_ONLY' };
  const attrs = { isEnabled: true, actions: [action], manualTagStartCondition: {} };
  verifyWorkflow(attrs);
  assert.throws(() => verifyWorkflow({ ...attrs, tagStartCondition: {} }));
  action.buildDistributionAudience = 'APP_STORE_ELIGIBLE';
  assert.throws(() => verifyWorkflow(attrs));
});

test('wait for checkout to identify a queued archive and require the exact SHA before reporting success', () => {
  for (const sourceCommit of [null, {}, { commitSha: '' }]) {
    verifyCommit({ executionProgress: 'PENDING', sourceCommit }, sha);
    assert.throws(() => verifyCommit({ executionProgress: 'COMPLETE', sourceCommit }, sha), /Missing/);
  }
  for (const executionProgress of ['PENDING', 'RUNNING', 'COMPLETE']) {
    verifyCommit({ executionProgress, sourceCommit: { commitSha: sha } }, sha);
    assert.throws(() => verifyCommit({ executionProgress, sourceCommit: { commitSha: old } }, sha), /Wrong/);
  }
});

test('retries resume running and processed archives, and rebuild failed archives only on request', () => {
  const run = { attributes: { executionProgress: 'RUNNING' } };
  assert.equal(canReuse(run, 'retry'), true);
  run.attributes.executionProgress = 'COMPLETE';
  run.attributes.completionStatus = 'FAILED';
  assert.throws(() => canReuse(run, 'release'));
  assert.equal(canReuse(run, 'retry'), false);
  run.attributes.completionStatus = 'SUCCEEDED';
  assert.equal(canReuse(run, 'retry'), true);
  assert.equal(canReuse(run, 'rollback'), false);
});

test('follow the exact CI build ID when Apple omits status and group data from the run', async () => {
  const run = '/v1/ciBuildRuns/run';
  const group = 'personal';
  const links = { data: [] };
  const get = async path => {
    if (path === run + '/builds?filter[app]=6744004900') return links;
    assert.equal(path, '/v1/builds/linked?include=betaGroups,buildBetaDetail,preReleaseVersion');
    return {
      data: {
        id: 'linked',
        attributes: { version: '1', processingState: 'VALID', buildAudienceType: 'INTERNAL_ONLY' },
        relationships: { betaGroups: { data: [{ id: group }] } }
      },
      included: [
        { type: 'buildBetaDetails', attributes: { internalBuildState: 'IN_BETA_TESTING' } },
        { type: 'preReleaseVersions', attributes: { version: '3.0.0' } }
      ]
    };
  };
  assert.equal(await versionForRun(run, group, get), undefined);
  links.data.push({ id: 'linked', attributes: { processingState: null } });
  assert.equal(await versionForRun(run, group, get), '3.0.0 (1)');
  assert.equal(await versionForRun(run, 'other', get), undefined);
  links.data.push({ id: 'other' });
  await assert.rejects(versionForRun(run, group, get), /one linked/);
});

test('an upload is ready only with successful processing, internal status and group assignment', () => {
  const attributes = { version: '24', buildAudienceType: 'INTERNAL_ONLY', processingState: 'PROCESSING' };
  const groups = [{ id: 'me' }];
  const detail = { internalBuildState: 'READY_FOR_BETA_TESTING' };
  const page = { data: { attributes, relationships: { betaGroups: { data: groups } } },
    included: [{ type: 'buildBetaDetails', attributes: detail }, { type: 'preReleaseVersions', attributes: { version: '3.0.0' } }] };
  assert.equal(readyVersion(page, 'me'), undefined);
  attributes.processingState = 'VALID';
  assert.equal(readyVersion(page, 'me'), undefined);
  detail.internalBuildState = 'IN_BETA_TESTING';
  assert.equal(readyVersion(page, 'other'), undefined);
  assert.equal(readyVersion(page, 'me'), '3.0.0 (24)');
  detail.internalBuildState = 'MISSING_EXPORT_COMPLIANCE';
  assert.throws(() => readyVersion(page, 'me'));
  attributes.processingState = 'INVALID';
  assert.throws(() => readyVersion(page, 'me'));
});

test('Apple token uses an ES256 signature and short expiration', () => {
  const { privateKey, publicKey } = generateKeyPairSync('ec', { namedCurve: 'P-256' });
  const [h, p, sig] = token({ ASC_PRIVATE_KEY: privateKey, ASC_ISSUER_ID: 'issuer', ASC_KEY_ID: 'key' }).split('.');
  const payload = JSON.parse(Buffer.from(p, 'base64url'));
  assert.equal(payload.iss, 'issuer');
  assert.ok(payload.exp - payload.iat < 1200);
  assert.ok(verify('sha256', Buffer.from(h + '.' + p), { key: publicKey, dsaEncoding: 'ieee-p1363' },
    Buffer.from(sig, 'base64url')));
});
