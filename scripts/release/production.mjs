// No Firebase project selection, function discovery, IAM changes or Hosting deploys.
import { execFileSync } from 'node:child_process';
import { setTimeout as sleep } from 'node:timers/promises';
import { pathToFileURL } from 'node:url';
import { git, shaPattern } from './github.mjs';

const parent = 'projects/gains-chat/locations/us-central1';
const name = parent + '/functions/chat';
const runtime = 'chat-runtime@gains-chat.iam.gserviceaccount.com';
const builder = 'projects/gains-chat/serviceAccounts/chat-build@gains-chat.iam.gserviceaccount.com';
const fields = 'name,state,labels,buildConfig(runtime,entryPoint,serviceAccount),serviceConfig(serviceAccountEmail,secretEnvironmentVariables)';
const mask = 'buildConfig.source,buildConfig.serviceAccount,serviceConfig.serviceAccountEmail,labels';

export function validateFunction(fn) {
  const { buildConfig, serviceConfig } = fn;
  const secrets = serviceConfig.secretEnvironmentVariables;
  if (fn.name !== name || fn.state !== 'ACTIVE' || buildConfig.entryPoint !== 'chat' ||
      buildConfig.runtime !== 'nodejs24' || secrets?.length !== 1 ||
      secrets[0].key !== 'TOKENROUTER_API_KEY' || secrets[0].secret !== 'TOKENROUTER_API_KEY' ||
      !['gains-chat', '386183518119'].includes(secrets[0].projectId)) {
    throw Error('Unexpected production function configuration');
  }
}

export function update(fn, storageSource, revision) {
  validateFunction(fn);
  if (!shaPattern.test(revision) || !storageSource?.bucket || !storageSource.object) throw Error('Missing source');
  return {
    name,
    buildConfig: { source: { storageSource }, serviceAccount: builder },
    serviceConfig: { serviceAccountEmail: runtime },
    labels: { ...fn.labels, 'gains-source': revision }
  };
}

export function sourceZip(sha) {
  if (!shaPattern.test(sha)) throw Error('Invalid source commit');
  const tree = sha + ':functions';
  const files = git('ls-tree', '-r', tree).split('\n').map(line => {
    if (!/^100(644|755) blob [a-f0-9]+\t[\w./-]+$/.test(line)) throw Error('Unexpected source file');
    return line.split('\t')[1];
  }).filter(file => !file.endsWith('.test.js') && !file.endsWith('.md'));
  if (files.some(file => /(^|\/)\./.test(file) || file.startsWith('node_modules/'))) throw Error('Unsafe source path');
  return execFileSync('git', ['archive', '--format=zip', tree, '--', ...files], { maxBuffer: 32 * 1024 * 1024 });
}

async function google(path, method = 'GET', body) {
  const response = await fetch('https://cloudfunctions.googleapis.com/v2/' + path, {
    method, headers: { authorization: 'Bearer ' + process.env.ACCESS_TOKEN, 'content-type': 'application/json' },
    body: JSON.stringify(body), redirect: 'error', signal: AbortSignal.timeout(60000)
  });
  if (!response.ok) throw Error('Cloud Functions ' + method + ' failed with HTTP ' + response.status);
  return response.json();
}

async function deploy() {
  const env = process.env;
  if (env.GITHUB_REF !== 'refs/heads/main' || env.GITHUB_EVENT_NAME !== 'push' ||
      git('rev-parse', 'HEAD') !== env.GITHUB_SHA || !env.ACCESS_TOKEN) throw Error('Expected main push');
  const revision = git('rev-parse', 'HEAD:functions');
  const fn = await google(name + '?fields=' + fields);
  validateFunction(fn);
  const matches = f => f.labels?.['gains-source'] === revision &&
    f.buildConfig.serviceAccount === builder && f.serviceConfig.serviceAccountEmail === runtime;
  if (matches(fn)) return console.log('Production chat already verified at ' + revision);
  const zip = sourceZip(env.GITHUB_SHA);
  const { uploadUrl, storageSource } = await google(parent + '/functions:generateUploadUrl', 'POST', { environment: 'GEN_2' });
  const dest = new URL(uploadUrl);
  if (dest.protocol !== 'https:' || !['storage.googleapis.com', 'storage.cloud.google.com'].includes(dest.hostname)) {
    throw Error('Unexpected Cloud Functions upload host');
  }
  const uploaded = await fetch(dest, { method: 'PUT', redirect: 'error', body: zip,
    headers: { 'content-type': 'application/zip' }, signal: AbortSignal.timeout(60000) });
  if (!uploaded.ok) throw Error('Production source upload failed with HTTP ' + uploaded.status);
  let op = await google(name + '?updateMask=' + mask, 'PATCH', update(fn, storageSource, revision));
  for (let n = 0; !op.done && n < 100; n++) {
    if (!op.name?.startsWith(parent + '/operations/')) throw Error('Unexpected operation');
    await sleep(10000);
    op = await google(op.name);
  }
  if (!op.done || op.error) throw Error('Inspect the production chat deployment in Cloud Functions');
  const live = await google(name + '?fields=' + fields);
  validateFunction(live);
  if (!matches(live)) throw Error('Production chat revision or identity mismatch');
  console.log('Verified active production chat at ' + revision);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) await deploy();
