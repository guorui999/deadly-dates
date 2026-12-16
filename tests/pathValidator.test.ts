import { it, expect } from "vitest";
import { validate } from "../assets/scripts/core/pathValidator";
import { events, endings } from "../assets/scripts/core/types";
it("all routes", () => {
  const v = validate();
  expect(v.nodes).toEqual(new Set(Object.keys(events)));
  expect(v.deaths.size).toBe(27);
  expect(v.ends).toEqual(new Set(endings));
  expect(v.trueRun?.progress).toBe(100);
}, 60000);
