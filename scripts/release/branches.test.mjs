import assert from 'node:assert/strict';
import test from 'node:test';
import { mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { git, receipts } from './github.mjs';
import { changed, chatPaths, planBeta, verifyPromotion } from './gate.mjs';
import { project, majorFile } from './version.mjs';
import { update, validateFunction, sourceZip } from './production.mjs';

test('only the named production function can be patched, preserving non-deployment settings', () => {
  const fn = {
    name: 'projects/gains-chat/locations/us-central1/functions/chat', state: 'ACTIVE',
    labels: { existing: 'label' },
    serviceConfig: { secretEnvironmentVariables: [
      {key: 'TOKENROUTER_API_KEY', secret: 'TOKENROUTER_API_KEY', projectId: 'gains-chat'}
    ] },
    buildConfig: { runtime: 'nodejs24', entryPoint: 'chat' }
  };
  const result = update(fn, { bucket: 'bucket', object: 'obj' }, 'a'.repeat(40));
  assert.equal(result.labels.existing, 'label');
  assert.deepEqual(Object.keys(result.serviceConfig), ['serviceAccountEmail']);
  assert.match(result.buildConfig.serviceAccount, /chat-build@/);
  for (const name of [fn.name + '2', fn.name.replace('gains-chat', 'gains-chat-beta')]) {
    assert.throws(() => validateFunction({ ...fn, name }));
  }
  assert.throws(() => validateFunction({ ...fn, state: 'FAILED' }));
});

test('compare each component to verified history and require an exact promotion tree', t => {
  const cwd = process.cwd();
  const dir = mkdtempSync(join(tmpdir(), 'gains-branches-'));
  t.after(() => { process.chdir(cwd); rmSync(dir, { recursive: true, force: true }); });
  process.chdir(dir);
  git('init', '-q');
  git('config', 'user.name', 'Fixture');
  git('config', 'user.email', 'test@example.invalid');
  git('config', 'commit.gpgsign', 'false');
  for (const folder of ['ios/GainsChat.xcodeproj', 'ios/TestFlight', 'ios/GainsChat', 'functions']) mkdirSync(folder, {recursive:true});
  const version = v => writeFileSync(project, ('MARKETING_VERSION = ' + v + ';\n').repeat(3));
  function commit(file, text) {
    writeFileSync(file, text);
    git('add', '.');
    git('commit', '-qm', file);
    return git('rev-parse', 'HEAD');
  }
  version('3.0.0');
  const first = commit('functions/index.js', 'previous');
  git('tag', 'verified-app-' + first + '-1');
  git('tag', 'verified-beta-' + first);
  const doc = commit('README.md', 'docs');
  assert.deepEqual(planBeta(doc), { app: false, backend: false, version: '3.0.0' });
  const tests = commit('functions/helper.test.js', 'test');
  assert.equal(planBeta(tests).backend, false);
  const chat = commit('functions/index.js', 'new');
  assert.deepEqual(planBeta(chat), { app: false, backend: true, version: '3.0.0' });
  assert.equal(sourceZip(chat).includes(Buffer.from('helper.test.js')), false);
  const wrong = commit('ios/GainsChat/file.swift', 'new');
  assert.throws(() => planBeta(wrong), /version/);
  version('3.1.0');
  const both = commit('ios/TestFlight/notes', 'new');
  assert.deepEqual(planBeta(both), { app: true, backend: true, version: '3.1.0' });
  const next = commit('other.md', 'still pending');
  assert.equal(planBeta(next).app, true);
  git('tag', 'verified-app-' + both + '-2', both);
  git('tag', 'verified-beta-' + both, both);
  assert.equal(receipts('app', next)[0].build, '2');
  assert.equal(changed(both, next, chatPaths), false);
  assert.deepEqual(planBeta(next), { app: false, backend: false, version: '3.1.0' });
  assert.equal(verifyPromotion('promote/' + both, both), both);
  assert.throws(() => verifyPromotion('promote/' + both, next));
  assert.throws(() => verifyPromotion('feat/change', both));
  version('4.0.0');
  const major = commit('ios/TestFlight/notes', 'newer');
  assert.throws(() => planBeta(major));
  assert.equal(planBeta(commit(majorFile, '4.0.0')).version, '4.0.0');
});
