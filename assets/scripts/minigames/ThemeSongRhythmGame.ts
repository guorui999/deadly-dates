import { MinigameBase } from "./MinigameBase";
export class ThemeSongRhythmGame extends MinigameBase {
  last = 0;
  update() {
    this.limit = 14.5;
    this.value = this.t % 1;
    this.hint = "光点越过中线时按空格 · 录制 " + this.step + "/8";
  }
  interact() {
    const beat = Math.floor(this.t);
    if (beat > this.last && Math.abs(this.t - beat - 0.5) < 0.21) {
      this.last = beat;
      if (++this.step === 8) this.result = 0;
    }
  }
}
