import { createCanvas, loadImage } from "@napi-rs/canvas";
import fs from "node:fs";
fs.mkdirSync("temp/mobile", { recursive: true });
fs.mkdirSync("public/ink", { recursive: true });
import {grids,motionUV} from './motion-atlas.mjs'
const sprites = {};
for (const file of fs.readdirSync("art").filter((f) => f.endsWith(".png"))) {
  const name = file.slice(0, -4),
    img = await loadImage("art/" + file),
    { width: w, height: h } = img;
  const canvas = createCanvas(w, h),
    ctx = canvas.getContext("2d");
  ctx.drawImage(img, 0, 0);
  if(grids[name]){
sprites[name]=motionUV(name,ctx,w,h)
const bytes=canvas.toBuffer('image/webp',88)
fs.writeFileSync('temp/mobile/'+name+'.webp',canvas.toBuffer('image/webp',71))
fs.writeFileSync('public/ink/'+name+'.webp',bytes)
continue}
  fs.writeFileSync(
    "temp/mobile/" + name + ".webp",
    canvas.toBuffer(
      "image/webp",
      name === "cast" || name === "stride" ? 81 : 67,
    ),
  );
  if (!["cast", "stride"].includes(name)) {
    fs.writeFileSync(
      "public/ink/" + name + ".jpg",
      canvas.toBuffer("image/jpeg", 92),
    );
    continue;
  }
  fs.copyFileSync("art/" + file, "public/ink/" + file);
  const data = ctx.getImageData(0, 0, w, h).data;
  const rows = name === "cast" ? 2 : 1;
  const boxes = (sprites[name] = []);
  for (let r = 0; r < rows; r++) {
    const y0 = (r * h) / rows,
      y1 = ((r + 1) * h) / rows;
    let sections = [],
      last = -20;
    for (let x = 0; x < w; x++) {
      let hits = 0;
      for (let y = y0; y < y1; y++) if (data[(y * w + x) * 4 + 3] > 65) hits++;
      if (hits < 2) continue;
      if (x - last > 6) sections.push([x, x]);
      else sections.at(-1)[1] = x;
      last = x;
    }
    console.log(name, r, sections);
    for (let [l, rr] of sections.filter(([a, b]) => b - a > 22)) {
      let top = h,
        bottom = 0;
      for (let y = y0; y < y1; y++)
        for (let x = l; x <= rr; x++)
          if (data[(y * w + x) * 4 + 3] > 65) {
            top = Math.min(top, y);
            bottom = Math.max(bottom, y);
          }
      boxes.push([l, top, rr - l + 1, bottom - top + 1]);
    }
  }
}
sprites.stride.splice(2, 1, [749, 14, 296, 692], [1046, 14, 452, 694]);
console.log(sprites);
fs.writeFileSync(
  "assets/scripts/ui/atlas.ts",
  "export const atlas=" + JSON.stringify(sprites),
);
