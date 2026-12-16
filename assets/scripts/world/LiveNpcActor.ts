export const behaviors = [
  "idle_face_player",
  "patrol_loop",
  "stalk_behind",
  "approach_threat",
  "knife_raise",
  "chainsaw_charge",
] as const;
export class LiveNpcActor {
  face = 1;
  vx = 0;
  roll = 0;
  origin: number;
  constructor(
    public id: string,
    public x: number,
    public depthY: number,
    public behavior: string,
  ) {
    this.origin = x;
  }
  step(dt: number, t: number, px: number) {
    const d = px - this.x;
    this.face = d < 0 ? -1 : 1;
    switch (this.behavior) {
      case "patrol_loop":
        this.vx = 46 * Math.cos(t * 0.65);
        break;
      case "stalk_behind":
        this.vx = (Math.abs(d) > 140 ? 115 : 0) * this.face;
        break;
      case "approach_threat":
        this.vx = (Math.abs(d) > 66 ? 75 : 0) * this.face;
        break;
      case "chainsaw_charge":
        this.vx = (Math.abs(d) > 55 ? 210 : 0) * this.face;
        break;
      default:
        this.vx = 0;
    }
    if(this.behavior==='patrol_loop'&&Math.abs(this.vx)>1)this.face=Math.sign(this.vx)
    this.x += this.vx * dt;
  }
}
