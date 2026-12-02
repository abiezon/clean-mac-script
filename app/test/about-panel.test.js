const test = require('node:test');
const assert = require('node:assert/strict');
const { buildAboutPanelOptions } = require('../about-panel');

const appInfo = {
  name: 'Clean Mac',
  version: '1.0.1',
  description: 'Interface desktop macOS para o clean-mac-script',
  license: 'MIT',
  electronVersion: '35.7.5',
  chromeVersion: '134.0.6998.205',
};

test('shows the app name and the installed version', () => {
  const options = buildAboutPanelOptions(appInfo);
  assert.equal(options.applicationName, 'Clean Mac');
  assert.equal(options.applicationVersion, '1.0.1');
});

test('credits the developer with GitHub user and email', () => {
  const { credits } = buildAboutPanelOptions(appInfo);
  assert.match(credits, /Arlindo Biezon Neto \(abiezon\) <abiezon@gmail\.com>/);
});

test('lists the description, repository and license', () => {
  const { credits, copyright } = buildAboutPanelOptions(appInfo);
  assert.match(credits, /Interface desktop macOS para o clean-mac-script/);
  assert.match(credits, /https:\/\/github\.com\/abiezon\/clean-mac-script/);
  assert.match(credits, /Licença MIT/);
  assert.match(copyright, /Arlindo Biezon Neto/);
});

test('credits Electron and Chromium with their versions', () => {
  const { credits } = buildAboutPanelOptions(appInfo);
  assert.match(credits, /Electron 35\.7\.5/);
  assert.match(credits, /Chromium 134\.0\.6998\.205/);
});
