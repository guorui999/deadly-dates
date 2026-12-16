import fs from "node:fs";
const f = "build/web-desktop/index.html";
const src = fs.readFileSync(f, "utf8");
const bootstrap = src.slice(
  src.indexOf("<!-- Polyfills bundle."),
  src.lastIndexOf("</body>"),
);
if (!bootstrap.includes("System.import"))
  throw Error("Unsupported Creator shell");
fs.writeFileSync(
  f,
  `<!DOCTYPE html><html lang="zh-CN"><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
<title>七日情债 · 27种完美死法</title>
<style>html,body,#GameDiv,#Cocos3dGameContainer,#GameCanvas{width:100%;height:100%;margin:0;outline:0;border:0;background:#040508;overflow:hidden;touch-action:none}</style>
</head><body>
<div id="GameDiv" cc_exact_fit_screen="true"><div id="Cocos3dGameContainer"><canvas id="GameCanvas" width="1280" height="720" tabindex="0"></canvas></div></div>
<script>document.getElementById('GameCanvas').focus()</script>
${bootstrap}</body></html>`,
);
