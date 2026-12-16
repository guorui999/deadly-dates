import { MinigameBase } from "./MinigameBase";
import { qteWindow } from "../core/GameState";
export class CarDodgeGame extends MinigameBase {
  get dir() {
    return this.r.id === "car" ? "a" : "d";
  }
  update() {
    this.limit = 2.5 + qteWindow(0.8, this.r);
    this.danger = 1250 - 950 * Math.max(0, (this.t - 2.5) / (this.limit - 2.5));
    this.hint =
      (this.t < 2.5 ? "准备 · " + (2.5 - this.t).toFixed(1) : "现在！") +
      "   " +
      this.dir.toUpperCase() +
      " 再按 Shift";
  }
  press(k: string) {
    if (this.t >= 2.5) {
      if (k === this.dir) this.step = 1;
      if (k === "shift" && this.step) {
        this.p.face = this.dir === "a" ? -1 : 1;
        this.p.roll = 0.35;
        this.result = 0;
      }
    }
  }
}
