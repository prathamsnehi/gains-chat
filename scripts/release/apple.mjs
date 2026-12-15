import { sign } from 'node:crypto';
import { appendFileSync } from 'node:fs';
import { setTimeout as sleep } from 'node:timers/promises';
import { pathToFileURL } from 'node:url';

const app = '6744004900';
const origin = 'https://api.appstoreconnect.apple.com';
const env = process.env;

export function token({ ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY }) {
  const encode = obj => Buffer.from(JSON.stringify(obj)).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const input = encode({ alg: 'ES256', kid: ASC_KEY_ID, typ: 'JWT' }) + '.' +
    encode({ iss: ASC_ISSUER_ID, iat: now - 10, exp: now + 600, aud: 'appstoreconnect-v1' });
  const signature = sign('sha256', Buffer.from(input), {
    key: ASC_PRIVATE_KEY, dsaEncoding: 'ieee-p1363'
  });
  return input + '.' + signature.toString('base64url');
}

async function request(path, body) {
  const url = new URL(path, origin);
  if (url.origin !== origin) throw Error('Unexpected Apple API origin');
  for (let attempt = 0; ; attempt++) {
    const response = await fetch(url, {
      method: body ? 'POST' : 'GET', redirect: 'error', signal: AbortSignal.timeout(30000),
      headers: { authorization: 'Bearer ' + token(env), 'content-type': 'application/json' },
      body: JSON.stringify(body)
    });
    if (response.ok) return response.json();
    // Never repeat a POST whose outcome is unknown. The next dispatch finds the existing run.
    if (body || attempt === 3 || (response.status !== 429 && response.status < 500)) {
      const result = await response.json().catch(() => ({}));
      throw Error(url.pathname + ' ' + response.status + ' ' + (result.errors?.[0]?.detail ?? 'Apple API error'));
    }
    await sleep(5000 * 2 ** attempt);
  }
}

async function find(path, predicate) {
  while (path) {
    const page = await request(path);
    const match = page.data.find(predicate);
    if (match) return match;
    path = page.links?.next;
  }
}

export function verifyWorkflow(attrs) {
  const archives = attrs.actions.filter(a => a.actionType === 'ARCHIVE');
  if (!attrs.isEnabled || !attrs.manualTagStartCondition || attrs.tagStartCondition ||
      attrs.branchStartCondition || attrs.pullRequestStartCondition || attrs.scheduledStartCondition ||
      archives.length !== 1 || archives[0].scheme !== 'GainsChatBeta' ||
      archives[0].buildDistributionAudience !== 'INTERNAL_ONLY') {
    throw Error('Expected a manual Xcode Cloud workflow with one internal-only GainsChatBeta archive');
  }
}

async function settings() {
  const { data: product } = await request('/v1/apps/' + app + '/ciProduct');
  const workflow = await find('/v1/ciProducts/' + product.id + '/workflows',
    w => w.attributes.name === 'Gains Chat — Internal Beta');
  if (!workflow) throw Error('Set up Gains Chat — Internal Beta in Xcode Cloud');
  verifyWorkflow(workflow.attributes);
  const group = await find('/v1/apps/' + app + '/betaGroups',
    g => g.attributes.name === 'Personal' && g.attributes.isInternalGroup);
  if (!group) throw Error('Missing Personal internal tester group');
  const { data: repo } = await request('/v1/ciWorkflows/' + workflow.id + '/repository');
  return { workflow, group, repo };
}

export async function versionForRun(path, groupID, get = request) {
  // The CI relationship can return a build ID with null attributes after distribution.
  const links = await get(path + '/builds?filter[app]=' + app);
  if (!links.data.length) return;
  if (links.data.length !== 1 || !links.data[0].id) throw Error('Expected one linked iOS build');
  const id = links.data[0].id;
  const build = await get('/v1/builds/' + id + '?include=betaGroups,buildBetaDetail,preReleaseVersion');
  if (build.data.id !== id) throw Error('Unexpected TestFlight build');
  return readyVersion(build, groupID);
}

export function readyVersion(page, groupID) {
  const build = page.data;
  if (!build) return;
  const { processingState, expired, buildAudienceType, version } = build.attributes;
  if (expired || ['FAILED', 'INVALID'].includes(processingState)) throw Error('Invalid or expired build');
  if (processingState !== 'VALID') return;
  if (buildAudienceType !== 'INTERNAL_ONLY') throw Error('Unexpected TestFlight audience');
  const included = type => page.included?.find(r => r.type === type)?.attributes;
  const state = included('buildBetaDetails')?.internalBuildState;
  if (['EXPIRED', 'PROCESSING_EXCEPTION', 'MISSING_EXPORT_COMPLIANCE'].includes(state)) {
    throw Error('App Store Connect requires attention: ' + state);
  }
  const marketing = included('preReleaseVersions')?.version;
  const assigned = build.relationships.betaGroups?.data?.some(g => g.id === groupID);
  if (state === 'IN_BETA_TESTING' && assigned && marketing) return marketing + ' (' + version + ')';
}

export function verifyCommit(attributes, expected) {
  // Apple may return an empty commitSha until checkout resolves the tag.
  const actual = attributes.sourceCommit?.commitSha;
  if (actual && actual !== expected) throw Error('Wrong Xcode Cloud commit');
  if (!actual && attributes.executionProgress === 'COMPLETE') throw Error('Missing Xcode Cloud commit');
}

export function canReuse(run, mode) {
  if (!run) return false;
  if (run.attributes.executionProgress !== 'COMPLETE') return true;
  if (mode === 'rollback') return false;
  if (run.attributes.completionStatus === 'SUCCEEDED') return true;
  if (mode !== 'retry') throw Error('Previous archive failed. Fix the cause and use retry.');
  return false;
}

async function deliver() {
  const { workflow, repo, group } = await settings();
  const sha = env.RELEASE_SHA;
  const runs = '/v1/ciWorkflows/' + workflow.id + '/buildRuns?sort=-number&limit=100';
  // Do not start a duplicate archive while the previous run's SHA is unresolved.
  let latest = (await request(runs)).data[0];
  for (let n = 0; latest && latest.attributes.executionProgress !== 'COMPLETE' &&
      !latest.attributes.sourceCommit?.commitSha && n < 12; n++) {
    await sleep(10000);
    latest = (await request(runs)).data[0];
  }
  if (latest && latest.attributes.executionProgress !== 'COMPLETE' &&
      latest.attributes.sourceCommit?.commitSha !== sha) throw Error('A different beta is still building');
  if (process.argv[2] === 'check') return;
  const canonical = 'refs/tags/testflight-' + sha;
  let ref;
  for (let tries = 0; !ref && tries < 30; tries++) {
    if (tries) await sleep(10000);
    ref = await find('/v1/scmRepositories/' + repo.id + '/gitReferences?limit=100',
      r => r.attributes.canonicalName === canonical && !r.attributes.isDeleted);
  }
  if (!ref) throw Error('Xcode Cloud has not indexed ' + canonical);
  let run = await find(runs, r => r.attributes.sourceCommit?.commitSha === sha);
  if (!canReuse(run, env.MODE)) {
    const relationship = ({ id, type }) => ({ data: { id, type } });
    const response = await request('/v1/ciBuildRuns', { data: {
      type: 'ciBuildRuns', relationships: {
        workflow: relationship(workflow), sourceBranchOrTag: relationship(ref)
      }
    }});
    run = response.data;
  }
  const path = '/v1/ciBuildRuns/' + run.id;
  console.log('Xcode Cloud run ' + run.id + ' for ' + sha);
  for (let tries = 0; tries < 180; tries++) {
    const { data: { attributes: a } } = await request(path);
    verifyCommit(a, sha);
    if (a.executionProgress === 'COMPLETE') {
      if (a.completionStatus !== 'SUCCEEDED') throw Error('Xcode Cloud ' + a.completionStatus);
      const version = await versionForRun(path, group.id);
      if (version) {
        if (!version.startsWith(env.EXPECTED_VERSION + ' (')) throw Error('Unexpected TestFlight version ' + version);
        const message = 'Gains Chat ' + version + ' ready for Personal in TestFlight · ' + sha;
        console.log(message);
        const build = version.match(/\((\d+)\)$/)?.[1];
        if (!build) throw Error('Invalid Apple build number');
        appendFileSync(env.GITHUB_OUTPUT, 'build=' + build + '\n');
        appendFileSync(env.GITHUB_STEP_SUMMARY, message + '\n');
        return;
      }
    }
    if (tries % 4 === 0) console.log('Build ' + a.number + ' · ' + (a.completionStatus || a.executionProgress) + ' · awaiting TestFlight');
    await sleep(30000);
  }
  throw Error('Timed out waiting for distribution. Retry to resume monitoring.');
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) await deliver();
