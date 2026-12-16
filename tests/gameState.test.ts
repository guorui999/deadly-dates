import { it, expect } from "vitest";
import {
  start,
  speedScale,
  qteWindow,
  vitalityMax,
  deltaH,
  resolveEnding,
  emotion,
} from "../assets/scripts/core/GameState";
import { NarrativeEngine } from "../assets/scripts/core/NarrativeEngine";
import { Loop } from "../assets/scripts/core/PriorityStateMachine";
it("scaling and love hate", () => {
  expect(speedScale(25)).toBe(0.8);
  expect(vitalityMax(7)).toBe(40);
  expect(qteWindow(1, start(7))).toBe(0.85);
  expect(deltaH(49, -10, true)).toBe(-12);
  expect(deltaH(50, 10, true)).toBe(13);
  expect(deltaH(50, -10, true)).toBe(-10);
});
it("death, memory and priority", () => {
  const e = new NarrativeEngine();
  e.choose(0);
  e.choose(1);
  e.run.npcs.wife.hatred = 1;
  e.rewind();
  expect(e.run.npcs.wife.hatred).toBe(85);
  expect(e.hint).toBeTruthy();
  e.fsm.enter(Loop.CRISIS_MINIGAME);
  e.openPhone();
  expect(e.phone).toBe(false);
  e.run.flags.drank_sutang_coffee_day4 =
    e.run.flags.wore_baijin_collar_day6 = true;
  expect(resolveEnding(e.run)).toContain("BASEMENT");
});
it("caught after 4s", () => {
  const e = new NarrativeEngine();
  e.run.id = "coffee";
  e.openPhone();
  e.tick(4);
  expect(e.phone).toBe(true);
  e.tick(0.01);
  expect(e.run.npcs.xia_xiaoman.obsession).toBe(65);
  expect(emotion("wife", { ...e.run.npcs.wife, alive: false })).toBe(
    "VENGEFUL_GHOST",
  );
});
