import { Painter, paper, red, gold } from "./Painter";
import { cards, MetaMemory } from "../core/types";
import { memory } from "./DeathCardOverlay";
export function gallery(p: Painter, m: MetaMemory, index: number) {
  const known = m.unlocked_deaths.includes(index + 1);
  if (known) memory(p, index + 1);
  else p.backdrop("home", 1, -140, -12, 1520, 760);
  p.rect(0, 0, 1280, 720, "#030607cc");
  p.text("渣男的27种死法", 79, 91, 41, paper, "left", true);
  p.text(
    "第 " +
      m.loop_count +
      " 次轮回     /     已找回 " +
      m.unlocked_deaths.length +
      " 段记忆",
    79,
    151,
    18,
    gold,
  );
  cards.forEach(([, a], i) => {
    const x = 82 + (i % 9) * 83,
      y = 213 + Math.floor(i / 9) * 119,
      open = m.unlocked_deaths.includes(i + 1);
    p.rect(
      x,
      y,
      69,
      102,
      i === index ? "#9a382fbb" : open ? "#c5b69b36" : "#12111299",
    );
    p.rect(x, y, 69, 1, open ? red : "#b4b1aa44");
    p.text(
      String(i + 1).padStart(2, "0"),
      x + 34,
      y + 41,
      25,
      open ? paper : "#7e7c78",
      "center",
      true,
    );
    p.text(
      open ? "残忆" : "封存",
      x + 34,
      y + 78,
      13,
      open ? gold : "#666560",
      "center",
    );
    p.hits.push({ x, y, w: 69, h: 102, key: "card" + i });
  });
  if (known) {
    const a = cards[index][1];
    p.text(a.title, 861, 246, 27, gold, "left", true, 375);
    p.wrap(a.comment, 863, 315, 335, 20);
  } else p.text("这一页，还没有字。", 865, 321, 20, "#9c9e94", "left", true);
  p.text("A / D   翻阅", 81, 618, 17, gold);
  p.text("Esc    返回", 1135, 91, 19, paper, "center");
  p.hits.push({ key: "escape", x: 1031, y: 40, w: 201, h: 97 });
}
