import { readFileSync, writeFileSync, readdirSync } from "node:fs";
const html = readFileSync("dist/index.html", "utf8");
const file = html.match(/src="\.\/(assets\/[^"]+.js)"/)[1];
const images = Object.fromEntries(
  readdirSync("dist/ink").map((name) => [
    name,
    "data:image/" +
      (name.endsWith("png") ? "png" : name.endsWith("webp")?"webp":"jpeg") +
      ";base64," +
      readFileSync("dist/ink/" + name).toString("base64"),
  ]),
);
writeFileSync(
  "dist/七日情债.html",
  html
    .replace(/<script [^>]+><\/script>/, "")
    .replace(
      "</html>",
      () =>
        "<script>globalThis.sevenArt=" +
        JSON.stringify(images) +
        ";" +
        readFileSync("dist/" + file, "utf8").replaceAll(
          "</script>",
          "<\\/script>",
        ) +
        "</script></html>",
    ),
);
