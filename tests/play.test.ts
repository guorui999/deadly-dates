import { it, expect } from "vitest";
import { Game } from "../assets/scripts/Game";
import { Painter } from "../assets/scripts/ui/Painter";
import { WebLocalAdapter } from "../assets/scripts/platform/WebLocalAdapter";
import { NarrativeEngine } from "../assets/scripts/core/NarrativeEngine";
import { start, copy } from "../assets/scripts/core/GameState";
class Memory extends WebLocalAdapter {
  s = "";
  load() {
    return this.s;
  }
  save(s: string) {
    this.s = s;
  }
  unlock() {}
}
class Silent extends Painter {
  sound() {}
}
function game() {
  return new Game(new Silent(Object.create(null)), new Memory());
}
it("keyboard from title to day eight without jumping or modifying values", () => {
  const g = game();
  const press = (k: string) => {
    g.down(k);
    g.up(k);
  };
  press("1");
  const dt = 0.025;
  for (let i = 0; i < 12000 && g.screen === "play"; i++) {
    const n = g.e.node,
      m = g.mini,
      a = g.w.player;
    if (g.e.phone) {
      for (const k of ["0", "4", "1", "4", "1", "2", "3", "tab"]) press(k);
    } else if (g.explore || m?.target) {
      const h = g.w.target(n),
        x = m?.target || h.x;
      if (m ? m.near(60) : h.near(a)) {
        g.up("a");
        g.up("d");
        press("e");
      } else g.down(a.x < x ? "d" : "a");
    } else if (m) {
      if (["car", "truck"].includes(n.game) && m.t > 2.53) {
        press(n.game === "car" ? "a" : "d");
        press("shift");
      }
      if (n.game === "chain" && m.t % 3 > 1.6 && m.step === Math.floor(m.t / 3))
        press(["a", "d", "a", "e"][m.step]);
      if (n.game === "rhythm" && Math.abs((m.t % 1) - 0.5) < 0.014)
        press("space");
    } else if (n.game !== "drag") press("1");
    g.tick(dt);
  }
  expect(
    g.screen,
    g.e.run.id + " result " + g.e.result + " x " + g.w.player.x,
  ).toBe("ending");
  expect(g.e.result).toContain("TRUE_END");
});
it("rolls delayed deaths back to a reversible decision", () => {
  for (const [id, i, card] of [
    ["coffee", 2, 20],
    ["truck", 1, 22],
  ] as const) {
    const e = new NarrativeEngine();
    e.run = start(id === "coffee" ? 2 : 3);
    e.run.id = id;
    e.checkpoint = copy(e.run);
    e.choose(i);
    if (id === "coffee") e.choose(0);
    e.choose(0);
    expect(e.result).toBe(card);
    e.rewind();
    expect(e.run.id).toBe(id);
  }
});
it("honors the 6 second timer and reloads the death screen", () => {
  const g = game();
  g.begin(1);
  g.tick(19);
  g.tick(6);
  g.tick(2.5);
  expect(g.e.result).toBe(1);
  const restored = new Game(g.p, g.platform);
  restored.down("2");
  expect(restored.screen).toBe("death");
  restored.down("e");
  expect(restored.e.run.id).toBe("thanks");
});
