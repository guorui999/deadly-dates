const { contextBridge, ipcRenderer } = require("electron");
contextBridge.exposeInMainWorld("steamBridge", {
  read: () => ipcRenderer.sendSync("seven", "read"),
  write: (s) => ipcRenderer.sendSync("seven", "write", s),
  unlock: (id) => ipcRenderer.sendSync("seven", "unlock", id),
});
