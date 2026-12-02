const test = require('node:test');
const assert = require('node:assert/strict');
const { compareVersions, findNewerRelease, releasePageUrl } = require('../update-check');

function release(tag_name, { prerelease = false, draft = false } = {}) {
  return { tag_name, prerelease, draft };
}

test('compares each part of the version as a number', () => {
  assert.ok(compareVersions('1.0.10', '1.0.9') > 0);
  assert.ok(compareVersions('1.0.9', '1.0.10') < 0);
  assert.equal(compareVersions('1.0.1', '1.0.1'), 0);
});

test('drops the leading v of a tag before comparing', () => {
  assert.ok(compareVersions('v1.0.2', '1.0.1') > 0);
});

test('picks a newer prerelease when it is the newest release', () => {
  const releases = [release('v1.0.1'), release('v1.1.0', { prerelease: true }), release('v1.0.2')];
  assert.deepEqual(findNewerRelease(releases, '1.0.1'), { version: '1.1.0', tag: 'v1.1.0' });
});

test('ignores draft releases', () => {
  const releases = [release('v2.0.0', { draft: true }), release('v1.0.1')];
  assert.equal(findNewerRelease(releases, '1.0.1'), null);
});

test('returns none when no release is above the installed version', () => {
  const releases = [release('v1.0.1'), release('v1.0.0')];
  assert.equal(findNewerRelease(releases, '1.0.1'), null);
});

test('ignores tags that are not x.y.z versions', () => {
  const releases = [release('nightly'), release('v1.2'), release('v1.0.2')];
  assert.deepEqual(findNewerRelease(releases, '1.0.1'), { version: '1.0.2', tag: 'v1.0.2' });
});

test('builds the release page from the tag', () => {
  assert.equal(
    releasePageUrl('v1.0.2'),
    'https://github.com/abiezon/clean-mac-script/releases/tag/v1.0.2',
  );
});
