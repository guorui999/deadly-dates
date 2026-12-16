import { Painter, ink, paper } from "./Painter";
export function evidence(p: Painter, title: string, body: string, day: number) {
  const c = p.c;
  p.rect(0, 0, 1280, 720, "#010706cc");
  c.save();
  c.translate(640, 335);
  c.rotate(-0.036);
  const page = c.createRadialGradient(-35, -20, 54, 0, 0, 372);
  page.addColorStop(0, "#e5dcc9");
  page.addColorStop(0.7, "#c9bda4");
  page.addColorStop(1, "#726957");
  const pts = [-306, 182, -306, -170];
  for (let i = 0; i < 153; i++)
    pts.push(
      -306 + 4 * i,
      -177 + Math.sin(i * 42) * 4 + Math.sin(i * 0.41) * 3,
    );
  pts.push(306, -176, 306, 169, 285, 186);
  p.path(pts, page);
  for (let i = 0; i < 1620; i++)
    p.rect(
      Math.sin(99 * i) * 299,
      Math.cos(i * 72) * 175,
      1.5,
      1.5,
      "#533e3115",
    );
  for (let i = 0; i < 7; i++) p.rect(-267, -79 + 34 * i, 534, 1, "#563d3252");
  p.rect(-267, -86, 534, 2, "#97423599");
  p.rect(-267, 141, 534, 2, "#97423599");
  p.text(
    "第 " + day + " 日     /     " + title,
    -257,
    -119,
    22,
    "#5d3129",
    "left",
    true,
  );
  const lines = body.match(/.{1,20}/gu) || [];
  lines.forEach((line, i) =>
    p.text(line, -243, -59 + i * 34, 23, "#342c29", "left", true),
  );
  p.text("陆沉", 175, 112, 23, "#463831", "left", true);
  c.rotate(0.18);
  c.strokeStyle = "#79553342";
  c.lineWidth = 3;
  c.beginPath();
  c.arc(186, -112, 61, 0.5, 5.8);
  c.stroke();
  c.restore();
  p.text("E    收起", 640, 632, 19, paper, "center", true);
  p.hits.push({ key: "e", x: 0, y: 0, w: 1280, h: 720 });
}
