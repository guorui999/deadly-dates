import { MinigameBase } from "./MinigameBase";
export class MirrorEscapeGame extends MinigameBase {
  initial = this.r.mood;
  update() {
    this.limit = 16;
    this.target = 180;
    this.r.mood = Math.max(0, this.initial * (1 - this.t / 16));
    this.hint = "向左靠近房门 · 连按 E 砸门 " + this.step + "/8";
  }
  interact() {
    if (this.near() && ++this.step >= 8) this.result = 0;
  }
}
