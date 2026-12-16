const { app, BrowserWindow, ipcMain } = require("electron");
const path = require("node:path");
const loadCreator = require("./creatorProtocol.cjs");
const steam = process.env.STEAM_APP_ID ? require("steamworks.js") : null;
const id = Number(process.env.STEAM_APP_ID);
if (steam && (!Number.isSafeInteger(id) || id <= 0))
  throw Error("Set STEAM_APP_ID");
const smoke = process.argv.includes("--smoke-test") && !steam;
app.whenReady().then(async () => {
  const client = steam?.init(id);
  const win = new BrowserWindow({
    show: !smoke,
    width: 1280,
    useContentSize: true,
    backgroundColor: "#050608",
    height: 720,
    autoHideMenuBar: true,
    webPreferences: {
      preload: client ? path.join(__dirname, "preload.cjs") : undefined,
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
      offscreen: smoke,
      backgroundThrottling: !smoke,
    },
  });
  win.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  win.webContents.on("will-navigate", (e) => e.preventDefault());
  ipcMain.on("seven", (e, action, arg) => {
    let result = "";
    if (!client || e.sender !== win.webContents) {
      e.returnValue = "";
      return;
    }
    try {
      const cloud = client.cloud,
        file = "seven-v1.json";
      if (action === "read" && cloud.fileExists(file))
        result = cloud.readFile(file);
      if (action === "write" && typeof arg === "string" && arg.length < 100000)
        cloud.writeFile(file, arg);
      if (
        action === "unlock" &&
        typeof arg === "string" &&
        /^[A-Z0-9_]+$/.test(arg)
      )
        client.achievement.activate(arg);
    } catch (err) {
      console.warn(String(err));
    } finally {
      e.returnValue = result;
    }
  });
  await loadCreator(win);
  if (smoke) {
    await new Promise((done) => setTimeout(done, 6000));
    const png = (await win.webContents.capturePage()).toPNG();
    require("node:fs").writeFileSync(
      path.join(app.getPath("temp"), "seven-desktop-boot.png"),
      png,
    );
    app.exit(png.length > 100000 ? 0 : 1);
  }
});
app.on("window-all-closed", () => app.quit());
