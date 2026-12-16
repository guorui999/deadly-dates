import { advance, start, copy, allies, resolveEnding } from "./GameState";
import { events, cards, RunState, layouts } from "./types";
export function validate() {
  const deaths = new Set<number>(),
    ends = new Set<string>(),
    nodes = new Set<string>(),
    stack = new Set<string>(),
    visited = new Set<string>();
  let trueRun: RunState | undefined;
  const witnesses = new Map<string | number, number[]>();
  function visit(r: RunState, path: number[]) {
    const id = r.id,
      n = events[id];
    if (stack.has(id) || !n?.choices.length || !layouts[n.scene])
      throw Error("Invalid node " + id);
    const key = JSON.stringify(r);
    if (visited.has(key)) return;
    visited.add(key);
    nodes.add(id);
    stack.add(id);
    n.choices.forEach((_, i) => {
      const x = copy(r),
        v = advance(x, i);
      if (v !== null && !witnesses.has(v)) witnesses.set(v, [...path, i]);
      if (v === null) visit(x, [...path, i]);
      else if (typeof v === "number") {
        if (!cards[v - 1]) throw Error(String(v));
        deaths.add(v);
        if (v >= 16 && v <= 18) ends.add(resolveEnding(x));
      } else {
        ends.add(v);
        if (allies(x).length === 6 && v.startsWith("TRUE")) trueRun = x;
      }
    });
    stack.delete(id);
  }
  visit(start(), []);
  return { witnesses, deaths, ends, nodes, trueRun };
}
