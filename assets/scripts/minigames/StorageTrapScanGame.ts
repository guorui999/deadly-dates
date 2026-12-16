import { MinigameBase } from "./MinigameBase";
export class StorageTrapScanGame extends MinigameBase {
  update() {
    this.limit = 28;
    this.target = [720, 240, 460][this.step];
    this.hint =
      "靠近按 E · " +
      ["观察货架，勿越过彩带", "回门后取扫把拨开碎纸", "退至死角挑开彩带"][
        this.step
      ];
    if (this.p.x > 815) this.result = 1;
  }
  interact() {
    if (this.near() && ++this.step === 3) this.result = 0;
  }
}
