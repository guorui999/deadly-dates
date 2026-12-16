import { MinigameBase } from "./MinigameBase";
import { allies } from "../core/GameState";
import { ids } from "../core/types";
export class FinalMirrorBossGame extends MinigameBase {
  team = allies(this.r);
  blockers = ids.slice(0, 6).filter((k) => this.r.npcs[k].hatred > 50);
  hp = 3 + this.team.length;
  update() {
    this.limit = 26 + this.team.length;
    this.target = [1370, 260, 1440][this.step];
    const period = 3.6 - 0.18 * this.blockers.length;
    this.danger = 1630 - (1650 * (this.t % period)) / period;
    this.lane = Math.floor(this.t / period) % 2 ? 247 : 190;
    if (
      !this.p.roll &&
      this.t > this.value &&
      ((Math.abs(this.p.x - this.danger) < 65 &&
        Math.abs(this.p.depthY - this.lane) < 32) ||
        this.blockers.some(
          (k) =>
            Math.abs(this.p.x - 390 - ids.indexOf(k) * 161) < 38 &&
            this.p.depthY > 222,
        ))
    ) {
      this.hp--;
      this.value = this.t + 1;
      if (this.hp <= 0) this.result = 1;
    }
    this.hint =
      "W/S 换道 · Shift 翻滚 · E 破镜 " +
      this.step +
      "/3   守护 " +
      this.hp +
      "   封路 " +
      this.blockers.length;
  }
  interact() {
    if (this.near() && ++this.step === 3) this.result = 0;
  }
}
