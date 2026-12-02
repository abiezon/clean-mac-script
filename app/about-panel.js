const DEVELOPER = 'Arlindo Biezon Neto (abiezon) <abiezon@gmail.com>';
const DEVELOPER_NAME = 'Arlindo Biezon Neto';
const REPOSITORY_URL = 'https://github.com/abiezon/clean-mac-script';
const COPYRIGHT_YEAR = 2026;

function buildAboutPanelOptions({ name, version, description, license, electronVersion, chromeVersion }) {
  const credits = [
    description,
    '',
    `Desenvolvido por ${DEVELOPER}`,
    REPOSITORY_URL,
    '',
    `Licença ${license}`,
    `Feito com Electron ${electronVersion} e Chromium ${chromeVersion}`,
  ].join('\n');

  return {
    applicationName: name,
    applicationVersion: version,
    copyright: `Copyright © ${COPYRIGHT_YEAR} ${DEVELOPER_NAME}`,
    credits,
  };
}

module.exports = { buildAboutPanelOptions };
