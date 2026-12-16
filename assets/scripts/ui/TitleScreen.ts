import { Painter, red, gold, paper } from "./Painter";
import { MetaMemory } from "../core/types";
export function title(p: Painter, m: MetaMemory, saved: boolean) {
  const c = p.c,
    t = p.t;
  p.backdrop("home", 1, -75 + Math.sin(t * 0.13) * 14, -22, 1536, 768);
  const g = c.createLinearGradient(0, 0, 1200, 0);
  g.addColorStop(0, "#040509f0");
  g.addColorStop(0.39, "#050807ba");
  g.addColorStop(0.75, "#09101218");
  g.addColorStop(1, "#0305067f");
  p.rect(0, 0, 1280, 720, g);
  p.film();
  p.text(
    "陆   沉    ·    第 " + (m.loop_count + 1) + " 次醒来",
    113,
    128,
    16,
    "#c2b3a0",
  );
  c.save();
  c.translate(102, 217);
  c.rotate(-0.03);
  for (let i = 0; i < 4; i++) {
    c.save();
    c.translate(i * 98, [0, 4, -3, 5][i]);
    c.rotate([-0.05, 0.04, -0.07, 0.04][i]);
    p.text(
      "七日情债"[i],
      0,
      0,
      104,
      i === 3 ? "#ad3c31" : "#e4e0cd",
      "left",
      true,
    );
    c.restore();
  }
  c.restore();
  p.text("二 十 七 种 完 美 死 法", 116, 312, 24, "#b4aea2", "left", true);
  const labels = ["开始轮回", "继续游戏", "死法图鉴"];
  for (let i = 0; i < 3; i++) {
    const y = 408 + i * 53;
    if (i === 1 && !saved) {
      p.text("继续游戏", 139, y, 23, "#5d5b55", "left", true);
      continue;
    }
    p.text(labels[i], 139, y, 23, paper, "left", true);
    p.text("0" + (i + 1), 105, y, 13, i ? gold : red);
    p.hits.push({ x: 84, y: y - 24, w: 253, h: 48, key: String(i + 1) });
  }
  p.text(
    "残忆   " +
      m.unlocked_deaths.length +
      " / 27      ·      结局   " +
      m.unlocked_endings.length +
      " / 7",
    109,
    624,
    16,
    "#a6a093",
  );
  if (!globalThis.wx) {
    p.text(
      p.clean ? "F7   剪影版" : "F7   完整版",
      1209,
      666,
      14,
      "#9e9f96",
      "right",
    );
    p.hits.push({ key: "f7", x: 1070, y: 627, w: 190, h: 79 });
  }
}
