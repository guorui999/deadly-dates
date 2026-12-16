export class HotspotInteractable {
  constructor(
    public x: number,
    public label: string,
    public depthY = 210,
    public radius = 95,
  ) {}
  near(p: { x: number; depthY: number }) {
    return Math.hypot(this.x - p.x, this.depthY - p.depthY) < this.radius;
  }
}
