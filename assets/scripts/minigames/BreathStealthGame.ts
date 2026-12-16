import { MinigameBase } from "./MinigameBase";
import { clamp } from "../core/GameState";
export class BreathStealthGame extends MinigameBase {
  get chain() {
    return this.r.id === "table";
  }
  get cue() {
    return ["a", "d", "a", "e"][this.step];
  }
  get safe() {
    return this.t % 3 > 1.4 && this.t % 3 < 2.8;
  }
  update(dt: number, keys: Set<string>) {
    this.limit = this.chain ? 15 : 11.1;
    const peek = keys.has("space"),
      threat = this.safe ? 0.18 : 1;
    this.value = clamp(
      this.value + dt * (threat * 24 + (peek ? 16 : 0) - (peek ? 0 : 21)),
    );
    this.hint =
      (this.chain
        ? (this.safe && this.step <= Math.floor(this.t / 3)
            ? "静音间隙 · 按 " + this.cue?.toUpperCase()
            : "听锯声，等待间隙") +
          "  " +
          this.step +
          "/4"
        : "第 " +
          Math.min(3, 1 + Math.floor(Math.max(0,this.t-2.1) / 3)) +
          " 次举刀 · 按住空格偷看，松开降噪") +
      "   紧张 " +
      Math.round(this.value);
    if (this.value >= 100) this.result = 1;
    else if (this.chain ? this.step === 4 : this.t >= 11.1) this.result = 0;
  }
  press(k: string) {
    if (this.chain && ["a", "d", "e"].includes(k)) {
      if (this.safe && k === this.cue && this.step <= Math.floor(this.t / 3))
        this.step++;
      else this.value += 32;
      if (this.value >= 100) this.result = 1;
    }
  }
}
