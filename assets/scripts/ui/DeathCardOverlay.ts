import { Painter, red, paper, gold } from "./Painter";
import { cards } from "../core/types";
const stage = [
  "home1",
  "street0",
  "office0",
  "street0",
  "nightlife0",
  "office0",
  "office1",
  "office1",
  "home0",
  "luxury0",
  "luxury0",
  "luxury0",
  "office0",
  "nightlife1",
  "lift1",
  "office1",
  "luxury1",
  "school1",
  "home1",
  "street1",
  "home0",
  "street0",
  "home0",
  "luxury0",
  "luxury0",
  "luxury1",
  "lift1",
];
export function memory(p: Painter, n: number) {
  const [id, a] = cards[n - 1],
    loc = stage[n - 1];
  if (!p.image(p.clean ? id + "_clean" : id, 0, 0, 1280, 720)) {
    p.backdrop(
      loc.slice(0, -1),
      Number(loc.slice(-1)),
      -Math.floor((n * 37) % 300),
      -60,
      1650,
      834,
    );
    p.rect(0, 0, 1280, 720, p.clean ? "#1b0103db" : "#14030977");
    p.actor(a.killer, 931, 1287, 4.35, -1, 0, "inner");
    p.film();
    p.crack(1003, 201, 381);
  }
}
export function death(p: Painter, n: number) {
  const a = cards[n - 1][1];
  memory(p, n);
  const g = p.c.createLinearGradient(0, 0, 1100, 0);
  g.addColorStop(0, "#040408ff");
  g.addColorStop(0.52, "#090404ec");
  g.addColorStop(1, "#13020200");
  p.rect(0, 0, 1280, 720, g);
  p.text("死 法    /    " + String(n).padStart(2, "0"), 85, 142, 21, gold);
  p.text(a.title, 81, 228, 48, "#ca5046", "left", true, 610);
  p.wrap(a.comment, 86, 318, 535, 23, paper);
  p.text("E    回溯至检查点", 87, 537, 23, paper, "left", true);
  p.text("Esc    返回标题", 367, 537, 19, gold);
  p.hits.push(
    { key: "e", x: 50, y: 490, w: 285, h: 105 },
    { key: "escape", x: 341, y: 490, w: 246, h: 105 },
  );
}
