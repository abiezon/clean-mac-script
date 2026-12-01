const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('cleanMac', {
  analyzeModule: (moduleName) => ipcRenderer.invoke('analyze-module', moduleName),
  cleanSelected: (payload) => ipcRenderer.invoke('clean-selected', payload),
  onCleanupLog: (callback) => {
    const listener = (_event, chunk) => callback(chunk);
    ipcRenderer.on('cleanup-log', listener);
    return () => ipcRenderer.removeListener('cleanup-log', listener);
  },
});
