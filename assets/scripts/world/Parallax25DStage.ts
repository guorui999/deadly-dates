import { clamp } from "../core/GameState";
export class Parallax25DStage {
  camera = 0;
  track(x: number, width: number) {
    this.camera = clamp(x - 600, 0, Math.max(0, width - 1280));
  }
  screen(x: number, layer: "far" | "mid" | "near" = "mid") {
    return x - this.camera * { far: 0.35, mid: 1, near: 1.25 }[layer];
  }
  scale(y: number, band: number[]) {
    return 1.08 - 0.22 * clamp((y - band[0]) / (band[1] - band[0]), 0, 1);
  }
}
