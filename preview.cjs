const { app, BrowserWindow } = require("electron");
const path = require("node:path"),
  fs = require("node:fs");
const native = process.argv.includes("--creator")
  ? require("./creatorProtocol.cjs")
  : null;
const testing = process.argv.includes("--capture");
if (testing) app.setPath("userData", path.resolve("temp/qa"));
app
  .whenReady()
  .then(async () => {
    const win = new BrowserWindow({
      show: !testing,
      width: 1280,
      height: 720,
      useContentSize: true,
      backgroundColor: "#050607",
      autoHideMenuBar: true,
      webPreferences: {
        nodeIntegration: false,
        contextIsolation: true,
        sandbox: true,
        backgroundThrottling: false,
        offscreen: testing,
      },
    });
    const web = win.webContents;
    if (testing) web.setFrameRate(30);
    web.on("console-message", (_, level, msg) => {
      if (level >= 2) console.log(msg.slice(0, 260));
    });
    if (native) await native(win);
    else await win.loadFile(path.resolve("dist/七日情债.html"));
    if (!testing) return;
    const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
    const shot = async (name) => {
      await sleep(380);
      fs.mkdirSync("dist/screens", { recursive: true });
      fs.writeFileSync(
        "dist/screens/" + (native ? "creator-" : "") + name + ".png",
        (await web.capturePage()).toPNG(),
      );
    };
    const press = async (keyCode) => {
      await web.executeJavaScript(
        'document.querySelector("canvas").dispatchEvent(new KeyboardEvent("keydown",{key:"' +
          keyCode +
          '",code:"' +
          (/^[0-9]$/.test(keyCode)
            ? "Digit" + keyCode
            : keyCode.length === 1
              ? "Key" + keyCode
              : keyCode) +
          '",bubbles:true}))',
      );
      await sleep(60);
      await web.executeJavaScript(
        'document.querySelector("canvas").dispatchEvent(new KeyboardEvent("keyup",{key:"' +
          keyCode +
          '",code:"' +
          (/^[0-9]$/.test(keyCode)
            ? "Digit" + keyCode
            : keyCode.length === 1
              ? "Key" + keyCode
              : keyCode) +
          '",bubbles:true}))',
      );
      await sleep(85);
    };
    await sleep(native ? 5300 : 700);
    await shot("title");
    await press("1");
    await sleep(3500);
    await shot("dialogue");
    await press("2");
    await shot("death");
    await press("E");
    await press("1");
    await shot("flash");
    for (const [day, name] of [
      ["2", "home"],
      ["3", "office"],
      ["5", "studio"],
      ["7", "motel"],
    ]) {
      await press("F8");
      await press(day);
      await shot(name);
    }
    app.quit();
  })
  .catch((e) => {
    console.error(e);
    app.exit(1);
  });
app.on("window-all-closed", () => app.quit());
