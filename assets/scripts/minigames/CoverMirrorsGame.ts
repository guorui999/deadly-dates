import { MinigameBase } from "./MinigameBase";
export class CoverMirrorsGame extends MinigameBase {
  update() {
    this.limit = 21;
    this.target = 290 + this.step * 275;
    this.hint =
      "黑布 · 靠近按 E 遮住" +
      ["卫生间镜", "梳妆镜", "玄关全身镜", "电视屏", "玻璃茶几"][this.step] +
      " " +
      this.step +
      "/5";
  }
  interact() {
    if (this.near()) {
      this.r.mirrors_covered = ++this.step;
      if (this.step === 5) this.result = 0;
    }
  }
}
