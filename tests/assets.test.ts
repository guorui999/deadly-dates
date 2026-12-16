import { it, expect } from "vitest";
import { readFileSync, existsSync } from "node:fs";
import { atlas } from "../assets/scripts/ui/atlas";
import { events, layouts, ids } from "../assets/scripts/core/types";
import { manifest } from "../assets/scripts/core/data";
import { GameLoopFSM, Loop } from "../assets/scripts/core/PriorityStateMachine";
import { NarrativeEngine } from "../assets/scripts/core/NarrativeEngine";
it("ships the fourteen plates, cast and gait cycle", () => {
  expect(Object.keys(layouts)).toHaveLength(14);
  expect(new Set(Object.values(events).map((n) => n.scene))).toEqual(
    new Set(Object.keys(layouts)),
  );
  for (const file of [
    "home",
    "office",
    "street",
    "luxury",
    "nightlife",
    "school",
    "lift",
    "cast",
    "stride",
  ]) {
    const data = readFileSync("art/" + file + ".png");
    const width = data.readUInt32BE(16),
      height = data.readUInt32BE(20);
    if (file === "cast" || file === "stride") {
      expect(atlas[file].length).toBe(file === "cast" ? 12 : 6);
      for (const [x, y, w, h] of atlas[file])
        expect(
          x >= 0 &&
            y >= 0 &&
            w > 0 &&
            h > 0 &&
            x + w <= width &&
            y + h <= height,
        ).toBe(true);
    } else expect(width).toBe(height);
  }
  expect(ids).toHaveLength(8);
  expect(
    Object.keys(manifest).filter((k) => k.endsWith("_clean")).length,
  ).toBeGreaterThanOrEqual(27);
  expect(existsSync("assets/Main.scene")).toBe(true);
});
it("allows explicit handoffs only and closes on a watching spouse", () => {
  const f = new GameLoopFSM();
  f.enter(Loop.CRISIS_MINIGAME);
  expect(f.enter(Loop.DIALOGUE_AVG)).toBe(false);
  expect(f.enter(Loop.DIALOGUE_AVG, { allow_downgrade: true })).toBe(true);
  const game = new NarrativeEngine();
  game.run.id = "foot";
  game.fsm = f;
  let caught = 0;
  game.bus.on("caught_checking_phone", () => caught++);
  game.openPhone();
  expect(caught).toBe(1);
  expect(game.phone).toBe(false);
  expect(game.result).toBe(21);
});
