import { RunState } from "../core/types";
import { SideScrollPlayer } from "../world/SideScrollPlayer";
export abstract class MinigameBase {
  t = 0;
  limit = 10;
  step = 0;
  hint = "";
  target = 0;
  value = 0;
  result: number | null = null;
  danger = 0;
  lane = 205;
  constructor(
    public r: RunState,
    public p: SideScrollPlayer,
  ) {}
  tick(dt: number, keys: Set<string>) {
    this.t += dt;
    this.update(dt, keys);
    if (this.t >= this.limit && this.result === null) this.result = 1;
  }
  abstract update(dt: number, keys: Set<string>): void;
  press(k: string) {
    if (k === "space" || k === "e") this.interact();
  }
  interact() {}
  near(radius = 90) {
    return Math.abs(this.p.x - this.target) < radius;
  }
}
