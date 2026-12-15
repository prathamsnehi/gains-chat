import { readFileSync, writeFileSync } from 'node:fs';
import { api, gh, git, repo } from './github.mjs';

export const project = 'ios/GainsChat.xcodeproj/project.pbxproj';
const setting = /\bMARKETING_VERSION\s*=\s*([^;]+);/g;

function parts(version) {
  const numbers = version.split('.').map(Number);
  if (numbers.length !== 3 || numbers.join('.') !== version ||
      numbers.some(n => !Number.isSafeInteger(n) || n < 0)) {
    throw Error('Invalid marketing version ' + version);
  }
  return numbers;
}

export function projectVersion(source) {
  const versions = [...source.matchAll(setting)].map(m => m[1]);
  if (versions.length !== 3 || new Set(versions).size !== 1) {
    throw Error('Expected matching Debug, Release and Beta marketing versions');
  }
  parts(versions[0]);
  return versions[0];
}

export function nextVersion(base, change) {
  const [major, minor, patch] = parts(base);
  if (change === 'patch') return [major, minor, patch + 1].join('.');
  if (change === 'minor') return [major, minor + 1, 0].join('.');
  if (change === (major + 1) + '.0.0') return change;
  throw Error('Choose patch, minor, or the next exact major version explicitly requested by the user');
}

// Use the shipped commit even when the feature branch or main is behind it.
// A rollback restores old code without resetting the version sequence.
export function lastReleaseSHA(runs) {
  for (const run of runs) {
    if (run.conclusion !== 'success' || run.head_branch !== 'main') continue;
    const match = run.display_title.match(/^TestFlight (?:release|retry) ([a-f0-9]{40})$/);
    if (match) return match[1];
  }
  throw Error('Cannot determine the last successful TestFlight release');
}

export function baseline() {
  const path = 'actions/workflows/testflight.yml/runs?event=workflow_dispatch&branch=main&status=success&per_page=20';
  const sha = lastReleaseSHA(api(path).workflow_runs);
  const source = gh('api', 'repos/' + repo + '/contents/' + project + '?ref=' + sha,
    '-H', 'Accept: application/vnd.github.raw+json');
  return { sha, version: projectVersion(source) };
}

export function versionedProject(source, base, change) {
  projectVersion(source);
  const next = nextVersion(base, change);
  return source.replace(setting, 'MARKETING_VERSION = ' + next + ';');
}

export function prepareVersion(change) {
  const branch = git('branch', '--show-current');
  if (!branch || branch === 'main') throw Error('Prepare a version on a feature branch');
  const base = baseline();
  const source = readFileSync(project, 'utf8');
  const updated = versionedProject(source, base.version, change);
  const next = projectVersion(updated);
  if (source !== updated) writeFileSync(project, updated);
  console.log('Last delivered ' + base.version + ' (' + base.sha.slice(0, 7) + ') → candidate ' + next);
}

export function checkVersion(base, sha, candidate, requestedMajor = '') {
  if (sha === base.sha && candidate !== base.version) throw Error('Version differs from the shipped commit');
  if (requestedMajor) {
    if (!/^[1-9]\d*\.0\.0$/.test(requestedMajor) || requestedMajor !== candidate) {
      throw Error('The requested major version must match the project');
    }
    if (sha !== base.sha) nextVersion(base.version, requestedMajor);
    return;
  }
  if (sha === base.sha && candidate === base.version) return;
  if (candidate === nextVersion(base.version, 'patch') || candidate === nextVersion(base.version, 'minor')) return;
  throw Error('Run ./scripts/testflight version patch or minor before committing. Major releases require an explicit user request and --major X.0.0');
}
