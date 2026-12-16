export function atmosphere(
  c: CanvasRenderingContext2D,
  t: number,
  x: number,
  out: boolean,
  mood: number,
) {
  const g = c.createRadialGradient(
    out ? x : 640,
    375,
    65,
    out ? x : 640,
    375,
    out ? 405 : 785,
  );
  g.addColorStop(0, "#00000000");
  g.addColorStop(
    0.65,
    "rgba(7,4,13," + (out ? 0.6 : 0.12 + 0.05 * Math.sin(2 * t)) + ")",
  );
  g.addColorStop(1, mood < 35 ? "#440817f5" : "#020209fa");
  c.fillStyle = g;
  c.fillRect(0, 0, 1280, 720);
}
