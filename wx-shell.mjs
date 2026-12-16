import fs from "node:fs";
const dir = "build/wechatgame/";
const game = JSON.parse(fs.readFileSync(dir + "game.json", "utf8"));
game.deviceOrientation = "landscape";
game.subpackages = [{ name: "ink", root: "ink/" }];
fs.writeFileSync(dir + "game.json", JSON.stringify(game, null, 2));
fs.writeFileSync(dir + "ink/game.js", "// Artwork subpackage.\n");
const f = dir + "game.js";
const orig = fs.readFileSync(f, "utf8");
if (!orig.includes('loadSubpackage({name:"ink"')) {
  if (!orig.includes("function __initApp ()"))
    throw Error("Creator bootstrap changed");
  fs.writeFileSync(
    f,
    orig.replace(
      "function __initApp ()",
      `function __initApp(){
wx.loadSubpackage({name:"ink", success:launchSeven,fail:()=>wx.showModal({title:"画面资源载入失败",content:"请检查网络后重试",showCancel:false,success:__initApp})})
}
function launchSeven ()`,
    ),
  );
}
const project = JSON.parse(
  fs.readFileSync(dir + "project.config.json", "utf8"),
);
project.appid = process.env.WX_APP_ID || "touristappid";
fs.writeFileSync(dir + "project.config.json", JSON.stringify(project, null, 2));
