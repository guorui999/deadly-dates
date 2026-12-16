import { it, expect } from "vitest";
import { validate } from "../assets/scripts/core/pathValidator";
import { Game } from "../assets/scripts/Game";
import { Painter } from "../assets/scripts/ui/Painter";
import { WebLocalAdapter } from "../assets/scripts/platform/WebLocalAdapter";
class Quiet extends Painter {
  sound() {}
}
class Local extends WebLocalAdapter {
  load() {
    return "";
  }
  save() {}
  unlock() {}
}
it("replays every DFS terminal with timed input, including the parallel routes", () => {
  const { witnesses } = validate();
  expect(witnesses.size).toBe(31);
  for (const [terminal, path] of witnesses) {
    const g = new Game(new Quiet(Object.create(null)), new Local());
    const key = (k: string) => {
      g.down(k);
      g.up(k);
    };
    key("1");
    for (const index of path) {
      const id = g.e.run.id;
      for (
        let frame = 0;
        frame < 1400 && g.e.run.id === id && g.screen === "play";
        frame++
      ) {
        const n = g.e.node,
          m = g.mini,
          a = g.w.player;
        if (g.e.phone) {
          for (const k of ["0", "4", "1", "4", "1", "2", "3", "tab"]) key(k);
        } else if (m && index === 1) {
          if (n.game === "breath") g.down("space");
        } else if (g.explore || m?.target) {
          const h = g.w.target(n),
            x = m?.target || h.x;
          if (m ? m.near(60) : h.near(a)) {
            g.up("a");
            g.up("d");
            key("e");
          } else g.down(a.x < x ? "d" : "a");
        } else if (m) {
          if (["car", "truck"].includes(n.game) && m.t > 2.53) {
            key(n.game === "car" ? "a" : "d");
            key("shift");
          }
          if (
            n.game === "chain" &&
            m.t % 3 > 1.6 &&
            m.step === Math.floor(m.t / 3)
          )
            key(["a", "d", "a", "e"][m.step]);
          if (n.game === "rhythm" && Math.abs((m.t % 1) - 0.5) < 0.014)
            key("space");
        } else if (n.game !== "drag") key(String(index + 1));
        g.tick(0.025);
      }
      if (g.screen === "play")
        expect(g.e.run.id, terminal + " stalled at " + id).not.toBe(id);
    }
    expect(g.e.result, terminal + " at " + g.e.run.id).toBe(terminal);
  }
}, 30000);
