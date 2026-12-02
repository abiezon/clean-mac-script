const { app, BrowserWindow, Menu, dialog, ipcMain, net, shell } = require('electron');
const path = require('path');
const { spawn } = require('child_process');
const { buildAboutPanelOptions } = require('./about-panel');
const { RELEASES_API_URL, findNewerRelease, releasePageUrl } = require('./update-check');

const ALLOWED_MODULES = new Set(['node', 'ai', 'docker', 'devtools', 'system']);

function getScriptPath() {
  if (app.isPackaged) {
    return path.join(process.resourcesPath, 'scripts', 'clean-mac.sh');
  }
  return path.resolve(__dirname, '..', 'clean-mac.sh');
}

function createWindow() {
  const win = new BrowserWindow({
    width: 960,
    height: 700,
    minWidth: 780,
    minHeight: 560,
    titleBarStyle: 'hiddenInset',
    backgroundColor: '#0f172a',
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
    },
  });

  win.loadFile(path.join(__dirname, 'renderer', 'index.html'));
}

function showMessage(options) {
  const parent = BrowserWindow.getFocusedWindow();
  return parent ? dialog.showMessageBox(parent, options) : dialog.showMessageBox(options);
}

async function checkForUpdates() {
  const installedVersion = app.getVersion();
  let newerRelease;
  try {
    const response = await net.fetch(RELEASES_API_URL, {
      headers: { Accept: 'application/vnd.github+json' },
    });
    if (!response.ok) {
      throw new Error(`GitHub respondeu ${response.status}`);
    }
    newerRelease = findNewerRelease(await response.json(), installedVersion);
  } catch (err) {
    await showMessage({
      type: 'error',
      message: 'Não foi possível procurar atualizações',
      detail: `Verifique sua conexão e tente novamente.\n\n${err.message}`,
    });
    return;
  }

  if (!newerRelease) {
    await showMessage({
      type: 'info',
      message: `Você está na versão mais recente (${installedVersion})`,
    });
    return;
  }

  const { response: clickedButton } = await showMessage({
    type: 'info',
    message: `Nova versão disponível: ${newerRelease.version}`,
    detail: `Você está na versão ${installedVersion}.`,
    buttons: ['Abrir página da versão', 'Agora não'],
    defaultId: 0,
    cancelId: 1,
  });
  if (clickedButton === 0) {
    await shell.openExternal(releasePageUrl(newerRelease.tag));
  }
}

function buildApplicationMenu() {
  return Menu.buildFromTemplate([
    {
      label: app.name,
      submenu: [
        { role: 'about' },
        {
          label: 'Procurar Atualizações…',
          click: () =>
            checkForUpdates().catch((err) =>
              showMessage({
                type: 'error',
                message: 'Não foi possível procurar atualizações',
                detail: err.message,
              }),
            ),
        },
        { type: 'separator' },
        { role: 'services' },
        { type: 'separator' },
        { role: 'hide' },
        { role: 'hideOthers' },
        { role: 'unhide' },
        { type: 'separator' },
        { role: 'quit' },
      ],
    },
    { role: 'editMenu' },
    { role: 'viewMenu' },
    { role: 'windowMenu' },
  ]);
}

ipcMain.handle('analyze-module', async (_event, moduleName) => {
  const args = ['--dry-run'];
  if (moduleName && moduleName !== 'all') {
    if (!ALLOWED_MODULES.has(moduleName)) {
      throw new Error(`Módulo inválido: ${moduleName}`);
    }
    args.push('--only', moduleName);
  }

  const scriptPath = getScriptPath();
  return new Promise((resolve, reject) => {
    const child = spawn('bash', [scriptPath, ...args], {
      env: { ...process.env, TERM: 'dumb' },
    });

    let stdout = '';
    let stderr = '';

    child.stdout.on('data', (chunk) => {
      stdout += chunk.toString();
    });
    child.stderr.on('data', (chunk) => {
      stderr += chunk.toString();
    });

    child.on('error', (err) => reject(err));
    child.on('close', (code) => {
      resolve({ code, stdout, stderr });
    });
  });
});

ipcMain.handle('clean-selected', async (event, { items, moduleName, aggressive }) => {
  const { execSync } = require('child_process');
  const os = require('os');
  const home = os.homedir();

  const getDisk = () => {
    const h = execSync("df -h / | awk 'NR==2 {print $4}'").toString().trim();
    const k = parseInt(execSync("df -k / | awk 'NR==2 {print $4}'").toString().trim(), 10) || 0;
    return { h, k };
  };

  const formatKb = (kb) => {
    if (kb <= 0) return '0B';
    if (kb >= 1048576) return `${(kb / 1048576).toFixed(2)} GB`;
    if (kb >= 1024) return `${(kb / 1024).toFixed(2)} MB`;
    return `${kb} KB`;
  };

  const before = getDisk();
  const sendLog = (msg) => event.sender.send('cleanup-log', `${msg}\n`);

  for (const item of items) {
    if (item.type === 'path') {
      const target = item.value;
      const keepRoot = target === `${home}/.Trash` || target === `${home}/Library/Logs`;
      try {
        if (keepRoot) {
          execSync(`find "${target}" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true`);
          sendLog(`[OK] Conteúdo limpo: ${target}`);
        } else {
          execSync(`rm -rf "${target}"`);
          sendLog(`[OK] Removido: ${target}`);
        }
      } catch (err) {
        sendLog(`[WARN] Falha ao remover ${target}: ${err.message}`);
      }
    } else if (item.type === 'docker-container') {
      try {
        execSync(`docker rm "${item.value}"`);
        sendLog(`[OK] Container removido: ${item.value}`);
      } catch (err) {
        sendLog(`[WARN] Falha ao remover container ${item.value}: ${err.message}`);
      }
    }
  }

  if (moduleName === 'docker' && aggressive) {
    try {
      execSync('docker image prune -a -f');
      sendLog('[OK] Imagens Docker não utilizadas removidas (modo agressivo)');
    } catch (err) {
      sendLog(`[WARN] Falha no docker image prune: ${err.message}`);
    }
  }

  const after = getDisk();
  const reclaimedKb = Math.max(0, after.k - before.k);

  return {
    code: 0,
    before: before.h,
    reclaimed: formatKb(reclaimedKb),
    after: after.h,
  };
});

ipcMain.handle('run-cleanup', async (event, { moduleName, aggressive }) => {
  const args = ['--yes'];
  if (aggressive) {
    args.push('--aggressive');
  }
  if (moduleName && moduleName !== 'all') {
    if (!ALLOWED_MODULES.has(moduleName)) {
      throw new Error(`Módulo inválido: ${moduleName}`);
    }
    args.push('--only', moduleName);
  }

  const scriptPath = getScriptPath();
  return new Promise((resolve, reject) => {
    const child = spawn('bash', [scriptPath, ...args], {
      env: { ...process.env, TERM: 'dumb' },
    });

    let stdout = '';
    let stderr = '';

    child.stdout.on('data', (chunk) => {
      const text = chunk.toString();
      stdout += text;
      event.sender.send('cleanup-log', text);
    });
    child.stderr.on('data', (chunk) => {
      const text = chunk.toString();
      stderr += text;
      event.sender.send('cleanup-log', `[stderr] ${text}`);
    });

    child.on('error', (err) => reject(err));
    child.on('close', (code) => {
      resolve({ code, stdout, stderr });
    });
  });
});

app.whenReady().then(() => {
  const { description, license } = require('./package.json');
  app.setAboutPanelOptions(buildAboutPanelOptions({
    name: app.getName(),
    version: app.getVersion(),
    description,
    license,
    electronVersion: process.versions.electron,
    chromeVersion: process.versions.chrome,
  }));
  Menu.setApplicationMenu(buildApplicationMenu());
  createWindow();
  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
