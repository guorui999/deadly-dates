import { clamp, speedScale } from "../core/GameState";
export enum PlayerControllerFSM {
  DRUNK_IMMOBILE,
  IDLE,
  WALK,
  SPRINT,
  DODGE_ROLL,
  FEAR_HEAVY_LEGS,
  BREATH_STEALTH,
  DEAD,
}
export class SideScrollPlayer {
  x = 250;
  depthY = 210;
  vx = 0;
  face = 1;
  roll = 0;
  cool = 0;
  state = PlayerControllerFSM.IDLE;
  step(
    dt: number,
    keys: Set<string>,
    mode: string,
    width: number,
    band: number[],
    mood: number,
  ) {
    const dir = Number(keys.has("d")) - Number(keys.has("a")),
      heavy = mode === "mirror",
      sprint = keys.has("shift"),
      F = PlayerControllerFSM;
    this.roll = Math.max(0, this.roll - dt);
    this.cool = Math.max(0, this.cool - dt);
    if (["breath", "chain", "drag", "dead"].includes(mode)) {
      this.state =
        mode === "drag"
          ? F.DRUNK_IMMOBILE
          : mode === "dead"
            ? F.DEAD
            : F.BREATH_STEALTH;
      this.vx = 0;
      return;
    }
    if (dir && !this.roll) this.face = dir;
    if (sprint && !this.cool && dir) {
      this.roll = 0.35;
      this.cool = 1.15;
    }
    this.state = this.roll
      ? F.DODGE_ROLL
      : heavy
        ? F.FEAR_HEAVY_LEGS
        : dir
          ? sprint
            ? F.SPRINT
            : F.WALK
          : F.IDLE;
    const v =
      (this.roll ? this.face * 530 : dir * (sprint ? 340 : 205)) *
      speedScale(mood) *
      (heavy ? 0.3 : 1);
    this.vx += (v - this.vx) * (1 - Math.exp(-14 * dt));
    this.x = clamp(this.x + this.vx * dt, 45, width - 45);
    this.depthY = clamp(
      this.depthY + 110 * dt * (Number(keys.has("w")) - Number(keys.has("s"))),
      band[0],
      band[1],
    );
  }
}
