const REPOSITORY = 'abiezon/clean-mac-script';
const RELEASES_API_URL = `https://api.github.com/repos/${REPOSITORY}/releases`;
const VERSION_PATTERN = /^v?(\d+)\.(\d+)\.(\d+)$/;

function parseVersion(version) {
  const match = VERSION_PATTERN.exec(String(version).trim());
  return match ? match.slice(1, 4).map(Number) : null;
}

function compareVersions(left, right) {
  const leftParts = parseVersion(left);
  const rightParts = parseVersion(right);
  if (!leftParts || !rightParts) {
    throw new Error(`Versão inválida: ${leftParts ? right : left}`);
  }
  for (let i = 0; i < 3; i += 1) {
    if (leftParts[i] !== rightParts[i]) return leftParts[i] - rightParts[i];
  }
  return 0;
}

function findNewerRelease(releases, installedVersion) {
  let newest = null;
  for (const release of releases) {
    if (release.draft || !parseVersion(release.tag_name)) continue;
    const candidate = newest ? newest.tag : installedVersion;
    if (compareVersions(release.tag_name, candidate) > 0) {
      newest = { version: release.tag_name.replace(/^v/, ''), tag: release.tag_name };
    }
  }
  return newest;
}

function releasePageUrl(tag) {
  return `https://github.com/${REPOSITORY}/releases/tag/${encodeURIComponent(tag)}`;
}

module.exports = { RELEASES_API_URL, compareVersions, findNewerRelease, releasePageUrl };
