import { MinigameBase } from "./MinigameBase";
export class PoisonCoffeeInspect extends MinigameBase {
  update() {
    const cup = this.r.id === "inspect";
    this.limit = cup ? 16 : 8;
    this.target = cup ? 560 : this.step ? 935 : 540;
    this.hint =
      "靠近按 E · " +
      (cup ? "检查杯沿的涟漪" : this.step ? "借拖把冲洗地面" : "抱开流浪猫");
  }
  interact() {
    if (this.near() && (this.r.id === "inspect" || ++this.step === 2))
      this.result = 0;
  }
}
