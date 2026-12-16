import { Painter, paper } from "./Painter";
import { NarrativeEngine } from "../core/NarrativeEngine";
import { configs, ids } from "../core/types";
export function debug(p: Painter, e: NarrativeEngine) {
  p.rect(62, 49, 1156, 618, "#080810fc");
  const r = e.run;
  p.text(
    r.id +
      "   心情 " +
      Math.round(r.mood) +
      "   开发 " +
      r.progress +
      "   余额 " +
      r.money,
    102,
    91,
  );
  ids.forEach((k, i) => {
    const v = r.npcs[k],
      y = 144 + i * 49;
    p.text(
      configs[k].display_name +
        "   H " +
        v.hatred +
        "   O " +
        v.obsession +
        "    " +
        v.state,
      103,
      y,
      19,
      paper,
    );
    ["H−", "H+", "O−", "O+"].forEach((s, j) =>
      p.button("mod" + i + j, s, 724 + j * 99, y - 19, 85, 38),
    );
  });
  for (let i = 1; i < 8; i++) p.button("" + i, "D" + i, 100 + i * 94, 538, 80);
  p.button("u", "解锁手机", 861, 537, 142);
  p.button("f8", "关闭 F8", 1021, 537, 135);
  p.button("m", "心情 +10", 194, 599, 168);
  p.button("p", "开发 +10", 381, 599, 168);
}
