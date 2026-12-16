import { Painter, paper } from "./Painter";
import { NarrativeEngine } from "../core/NarrativeEngine";
import { layouts } from "../core/types";
export function hud(p: Painter, e: NarrativeEngine, move: boolean, t: number) {
  const r = e.run,
    c = p.c;
  if (t < 4 || p.status) {
    c.save();
    c.globalAlpha = p.status ? 1 : Math.min(1, 4 - t);
    p.text(
      "第 " + r.day + " 日   ·   " + layouts[e.node.scene].name,
      58,
      51,
      19,
      "#d5d1bf",
      "left",
      true,
    );
    if (p.status)
      p.text(
        "心情  " +
          Math.ceil(r.mood) +
          "     精力  " +
          r.vitality_current +
          "     开发  " +
          r.progress +
          "%",
        1210,
        52,
        17,
        paper,
        "right",
      );
    c.restore();
  }
  if (!move || !p.touch) return;
  c.save();
  c.globalAlpha = 0.62;
  if (r.flags.phone) p.button("tab", "手机", 1124, 29, 104);
  ["a", "d", "w", "s", "shift", "space", "e"].forEach((k, i) => {
    const x = [85, 245, 165, 165, 941, 1051, 1179][i],
      y = [600, 600, 540, 661, 609, 609, 594][i];
    p.oval(x, y, 38, 38, "#0b1011cf");
    c.strokeStyle = "#ede2ccaa";
    c.lineWidth = 1;
    c.stroke();
    p.text(
      ["←", "→", "↑", "↓", "闪避", "屏息", "E"][i],
      x,
      y,
      19,
      paper,
      "center",
    );
    p.hits.push({ key: k, x: x - 42, y: y - 43, w: 84, h: 86 });
  });
  c.restore();
}
