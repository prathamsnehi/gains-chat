import { execFileSync } from 'node:child_process';

export const repo = 'prathamsnehi/gains-chat';
export const shaPattern = /^[a-f0-9]{40}$/;
const output = { encoding: 'utf8', maxBuffer: 16 * 1024 * 1024 };
export const git = (...args) => execFileSync('git', args, output).trim();
export const gh = (...args) => execFileSync('gh', args, output).trim();
export const api = path => JSON.parse(gh('api', 'repos/' + repo + (path ? '/' + path : '')));

export function checkPR(pr, sha) {
  if (pr.state !== 'open' || pr.head.repo?.full_name !== repo || pr.head.sha !== sha ||
      pr.base.ref !== 'beta' || ['beta', 'main'].includes(pr.head.ref) ||
      pr.head.ref.startsWith('promote/') || pr.user.login !== repo.split('/')[0]) {
    throw Error('Expected the tested head of an owner-created feature PR into beta');
  }
}

// Bootstrapped from the verified Personal build delivered before the beta branch existed.
export const initial = { sha: '6c054d8acdbe5db44348d65c4c374bd7a6002b7c', build: '1' };

export function receipts(kind, tip) {
  const prefix = 'verified-' + kind + '-';
  const tags = git('tag', '--list', prefix + '*', '--format=%(objectname) %(refname:strip=2)');
  const byCommit = new Map();
  for (const line of tags.split('\n')) {
    if (!line) continue;
    const [sha, name] = line.split(' ');
    const suffix = name.slice(prefix.length);
    const [key, build] = suffix.split('-');
    if (key !== sha || (kind === 'app' ? !/^\d+$/.test(build) : suffix !== sha)) {
      throw Error('Invalid delivery tag ' + name);
    }
    byCommit.set(sha, { sha, build });
  }
  return git('rev-list', '--first-parent', tip).split('\n').filter(s => byCommit.has(s)).map(s => byCommit.get(s));
}

export function pin(name, sha) {
  if (!shaPattern.test(sha) || !/^[a-z0-9-]+$/.test(name)) throw Error('Invalid delivery tag');
  const ref = 'refs/tags/' + name;
  const existing = api('git/matching-refs/tags/' + name).find(r => r.ref === ref);
  if (existing) {
    if (existing.object.sha !== sha) throw Error('Tag mismatch');
    return;
  }
  gh('api', '-X', 'POST', 'repos/' + repo + '/git/refs', '-f', 'ref=' + ref, '-f', 'sha=' + sha);
}
