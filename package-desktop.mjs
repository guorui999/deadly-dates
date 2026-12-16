import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
const require = createRequire(import.meta.url);
const base = path.resolve("release/" + process.platform + "-" + process.arch);
const src = path.dirname(require.resolve("electron/package.json")) + "/dist";
if (!fs.existsSync("build/web-desktop/ink/school.jpg"))
  throw Error("Build Creator Web Desktop with all artwork first");
if (!["win32", "darwin"].includes(process.platform))
  throw Error("Run on Windows or macOS");
const mac = process.platform === "darwin";
const app =
  base + (mac ? "/Electron.app/Contents/Resources/app" : "/resources/app");
fs.mkdirSync(base, { recursive: true });
function copy(src, dest) {
  if (mac) {
    fs.cpSync(src, dest, {
      recursive: true,
      verbatimSymlinks: true,
      filter: (f) => !f.endsWith("default_app.asar"),
    });
    return;
  }
  if (fs.statSync(src).isDirectory()) {
    fs.mkdirSync(dest, { recursive: true });
    for (const file of fs.readdirSync(src)) {
      if (file === "default_app.asar") continue;
      copy(path.join(src, file), path.join(dest, file));
    }
  } else {
    fs.copyFileSync(src, dest);
  }
}
copy(src, base);
fs.mkdirSync(app, { recursive: true });
for (const file of [
  "desktop.cjs",
  "preload.cjs",
  "creatorProtocol.cjs",
  "build/web-desktop",
  "node_modules/steamworks.js",
])
  copy(file, app + "/" + file);
fs.writeFileSync(
  app + "/package.json",
  JSON.stringify({
    name: "deadly-dates",
    version: "1.0.0",
    main: "desktop.cjs",
  }),
);
if (!mac) fs.renameSync(base + "/electron.exe", base + "/七日情债.exe");
console.log(base);
