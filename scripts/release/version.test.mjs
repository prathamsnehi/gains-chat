import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { checkVersion, lastReleaseSHA, nextVersion, project, projectVersion, versionedProject } from './version.mjs';

const base = { sha: 'a'.repeat(40), version: '3.1.1' };
const candidate = 'b'.repeat(40);

test('patch and minor advance one component, including multi-digit versions', () => {
  assert.equal(nextVersion('3.1.1', 'patch'), '3.1.2');
  assert.equal(nextVersion('3.1.0', 'minor'), '3.2.0');
  assert.equal(nextVersion('3.9.17', 'minor'), '3.10.0');
  assert.equal(nextVersion('3.1.9', 'patch'), '3.1.10');
  for (const v of ['3.1.2', '3.2.0']) checkVersion(base, candidate, v);
  for (const v of ['3.1.0', '3.1.1', '3.1.3', '3.2.1', '3.3.0', '4.0.0']) {
    assert.throws(() => checkVersion(base, candidate, v));
  }
});

test('major requires an exact matching request for the next X.0.0', () => {
  assert.equal(nextVersion('3.9.7', '4.0.0'), '4.0.0');
  checkVersion(base, candidate, '4.0.0', '4.0.0');
  for (const v of ['major', 'auto', '3.0.0', '4.0.1', '5.0.0']) {
    assert.throws(() => nextVersion(base.version, v));
    assert.throws(() => checkVersion(base, candidate, v, v));
  }
  assert.throws(() => checkVersion(base, candidate, '3.1.2', '4.0.0'));
});

test('a retry reuses the shipped SHA, and failures and rollbacks never reset the baseline', () => {
  const run = (mode, sha) => ({ display_title: 'TestFlight ' + mode + ' ' + sha,
    conclusion: 'success', head_branch: 'main' });
  const skipped = [
    { ...run('release', candidate), conclusion: 'failure' },
    { ...run('release', candidate), head_branch: 'topic' },
    run('rollback', candidate)
  ];
  assert.throws(() => lastReleaseSHA(skipped));
  assert.equal(lastReleaseSHA([...skipped, run('retry', base.sha), run('release', candidate)]), base.sha);
  checkVersion(base, base.sha, base.version);
  assert.throws(() => checkVersion(base, base.sha, '3.1.2'));
});

test('preparation is idempotent across the three app configurations and leaves the build number intact', () => {
  const source = readFileSync(new URL('../../' + project, import.meta.url), 'utf8');
  const updated = versionedProject(source, base.version, 'minor');
  assert.equal(projectVersion(updated), '3.2.0');
  assert.equal(versionedProject(updated, base.version, 'minor'), updated);
  assert.equal(updated.replaceAll('MARKETING_VERSION = 3.2.0;', 'MARKETING_VERSION = ' + projectVersion(source) + ';'), source);
  assert.throws(() => projectVersion(updated.replace('3.2.0;', '3.1.0;')));
  assert.throws(() => projectVersion(updated.replaceAll('3.2.0;', '3.02.0;')));
  assert.throws(() => projectVersion(''));
});
