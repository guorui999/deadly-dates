import { Painter, paper, red, names } from "./Painter";
import { NarrativeEngine } from "../core/NarrativeEngine";
export function dialogue(p: Painter, e: NarrativeEngine, left: number) {
  const n = e.node,
    a = e.run.npcs[n.speaker],
    danger = a?.hatred >= 60 || a?.obsession >= 85,
    t = p.t;
  const c = p.c,
    bottom = c.createLinearGradient(0, 423, 0, 700);
  bottom.addColorStop(0, "#00000000");
  bottom.addColorStop(0.51, "#030506ef");
  bottom.addColorStop(1, "#020304");
  p.rect(0, 423, 1280, 297, bottom);
  if (n.choices.length > 1 && n.game !== "drag") {
    const h = n.choices.length * 50 + 28,
      y = 323 - h / 2;
    const g = c.createRadialGradient(640, 323, 24, 640, 323, 420);
    g.addColorStop(0, "#000000f7");
    g.addColorStop(0.6, "#010303cf");
    g.addColorStop(1, "#00000000");
    p.rect(210, 0, 860, 720, g);
    n.choices.forEach((v, i) => {
      const yy = y + 39 + i * 50;
      p.text(i + 1 + "   " + v.label, 640, yy, 23, paper, "center", true, 725);
      p.hits.push({ key: String(i + 1), x: 273, y: yy - 22, w: 734, h: 45 });
    });
    if (n.seconds) {
      p.rect(451, y + h + 5, 378, 1, "#ded9c751");
      p.rect(451, y + h + 4, (378 * left) / n.seconds, 2, red);
    }
  } else if (n.game !== "drag") {
    p.hits.push({ key: "e", x: 0, y: 100, w: 1280, h: 612 });
    p.text("﹀", 640, 688 + Math.sin(t * 3) * 3, 18, "#dfdbca");
    p.text(n.choices[0].label, 640, 657, 17, "#b9ac92", "center", true);
  }
  const size = 21;
  p.text(
    names[n.speaker],
    137,
    577,
    size,
    danger ? "#bd7562" : "#71aa98",
    "left",
    true,
  );
  const text = n.text.match(/.{1,41}/gu) || [];
  text.forEach((line, i) =>
    p.text(line, 262, 577 + 33 * i, size, paper, "left", true),
  );
  if (e.hint)
    p.text("「" + e.hint + "」", 640, 512, 17, "#e39980", "center", true, 980);
  if (n.allow_sneak_phone) {
    p.text("Tab   查看手机", 1185, 663, 16, "#aea698", "right");
    p.hits.push({ key: "tab", x: 1024, y: 620, w: 210, h: 90 });
  }
}
