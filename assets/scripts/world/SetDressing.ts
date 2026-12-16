import { Painter, red, paper, gold, ink } from "../ui/Painter";
import { SceneManager } from "./SceneManager";
export function dress(p: Painter, w: SceneManager, id: string) {
  const k = w.scene,
    t = p.t,
    c = p.c;
  c.save();
  c.translate(-w.camera, 0);
  const door = (x: number, label: string) => {
    p.rect(x - 87, 144, 174, 316, "#1d1822");
    p.rect(x - 77, 155, 154, 302, "#52343a");
    for (const y of [170, 298]) {
      p.rect(x - 62, y, 124, 116, "#75474a");
      p.rect(x - 58, y + 4, 116, 108, "#452c36");
    }
    p.oval(x + 53, 319, 6, 6, gold);
    p.rect(x - 55, 215, 110, 39, ink);
    p.text(label, x, 234, 19, gold, "center");
  };
  const table = (x: number, y: number, width: number) => {
    p.rect(x, y, width, 18, "#6f4841");
    p.rect(x, y + 17, width, 8, "#301d25");
    for (const a of [x + 13, x + width - 27])
      p.rect(a, y + 20, 14, 78, "#2b1e28");
  };
  if (k.startsWith("apartment")) {
    door(961, "画 室");
    door(1360, "1 4 0 2");
    p.rect(37, 173, 225, 139, "#221e28");
    p.rect(45, 181, 209, 123, "#41424d");
    for (let i = 0; i < 16; i++)
      p.rect(47, 182 + ((t * 45 + i * 8) % 121), 206, 1, "#cbcbd521");
    table(414, 384, 308);
    for (let i = 0; i < 4; i++) {
      p.oval(450 + i * 72, 381, 23, 6, paper);
      p.oval(450 + i * 72, 379, 18, 4, "#ae754b");
    }
    if (k !== "apartment_day") {
      p.oval(751, 485, 71, 10, "#804937");
      for (let j = 0; j < 17; j++) {
        const x = 754 + Math.sin(j * 4) * 83,
          y = 480 + Math.cos(j * 11) * 18;
        p.path([x, y, x + j, y + 6, x + 9, y - 5], paper);
      }
    }
    if (id === "meat") p.rect(1125, 347, 78, 14, "#771e25");
  }
  if (k === "storage_room") {
    door(156, "出 口");
    p.path([242, 463, 263, 283], gold, 5);
    p.path([234, 423, 254, 423, 264, 465, 215, 465], "#ae805b");
    c.save();
    c.translate(719, 455);
    c.rotate(0.085);
    p.rect(-112, -317, 224, 316, "#26252b");
    for (let j = 0; j < 4; j++) {
      p.rect(-104, -301 + j * 75, 208, 63, "#685246");
      p.rect(-13, -277 + j * 75, 26, 10, ink);
    }
    c.restore();
    p.path([702, 353, 792, 469, 962, 465], red, 3);
    for (let j = 0; j < 33; j++) {
      const x = 560 + ((j * 47) % 356);
      p.rect(x, 465 + 14 * Math.cos(j), 16, 6, "#ada197");
    }
    p.oval(1180, 300, 100, 163, gold);
    p.oval(1180, 300, 92, 155, "#151720");
    if (id === "scan")
      p.path([1050, 455, 1090, 135, 1270, 135, 1302, 455], "#887579");
  }
  if (k === "street_alley") {
    for (let i = 0; i < 9; i++)
      p.path(
        [
          463 + i * 79,
          457,
          503 + i * 79,
          457,
          480 + i * 79,
          608,
          415 + i * 79,
          608,
        ],
        "#aca9a336",
      );
    p.rect(372, 156, 13, 300, ink);
    p.rect(345, 119, 66, 160, "#171322");
    for (let i = 0; i < 3; i++)
      p.oval(378, 151 + i * 48, 17, 17, i === 0 ? red : "#343139");
    p.rect(1382, 156, 156, 300, gold);
    p.rect(1389, 164, 142, 284, "#3d4555");
    p.crack(1463, 293, 116);
  }
  if (k === "school_cafe") {
    door(956, "旧档案室");
    p.rect(194, 164, 376, 63, "#4b2431");
    p.text("通 宵 网 吧    /    24 H", 381, 196, 27, paper, "center");
    p.oval(707, 266, 100, 22, "#962d41");
    p.rect(705, 266, 4, 132, ink);
  }
  if (k === "shabby_motel" || k === "hotel_motel") {
    door(514, k === "hotel_motel" ? "旅 店" : "3 0 1");
    for (let i = 0; i < 10; i++) {
      p.rect(790 + i * 21, 137, 18, 160, "#49353b");
      p.rect(790 + i * 21, 136, 3, 160, "#745058");
    }
    if (k === "shabby_motel") {
      p.oval(1065, 317, 81, 23, "#877678");
      p.rect(842, 325, 346, 112, "#5f5157");
      p.actor("lu_anan", 1097, 454, 0.83, -1);
      p.text("周小念", 1094, 309, 16, paper, "center");
    } else {
      p.oval(542, 472, 27, 15, "#231d26");
      p.oval(521, 457, 13, 13, ink);
      p.path([510, 453, 511, 433, 520, 447, 534, 436, 535, 456], ink);
    }
  }
  if (k === "office_floor") {
    p.rect(60, 127, 312, 58, "#191826");
    p.text(
      id === "song" ? "录音中    ●    STUDIO" : "星 渊 互 动    /    设 计 组",
      216,
      154,
      21,
      id === "song" ? red : paper,
      "center",
    );
    if (id === "flyer")
      for (let j = 0; j < 39; j++) {
        const y = (j * 138 + t * 72) % 640,
          x = (j * 167 + Math.sin(t + j) * 83) % 1470;
        p.rect(x, y, 32, 48, "#ccc3b6");
        p.rect(x + 6, y + 7, 21, 22, "#433844");
      }
  }
  if (k === "shen_mansion") {
    p.rect(120, 165, 542, 184, "#36535e");
    for (let i = 0; i < 37; i++)
      p.rect(
        125 + ((i * 61) % 476),
        188 + i * 4,
        30 + 15 * Math.sin(t + i),
        2,
        "#bfcddd68",
      );
    p.rect(105, 341, 588, 18, "#84736c");
    table(885, 337, 240);
    p.oval(901, 330, 21, 8, paper);
  }
  if (k === "red_rose_manor") {
    for (let i = 0; i < 10; i++) {
      const x = 180 + i * 132;
      p.rect(x - 35, 271, 70, 156, "#301420");
      p.oval(x, 273, 35, 26, "#52192a");
      p.text(String(i + 1).padStart(2, "0"), x, 307, 17, gold, "center");
    }
    p.rect(86, 365, 1370, 107, "#671a2c");
    for (let j = 0; j < 10; j++) {
      p.oval(180 + j * 132, 364, 43, 8, paper);
      p.rect(216 + j * 132, 297, 7, 62, paper);
      p.oval(219 + j * 132, 286, 4, 9 + Math.sin(j + t * 7) * 3, gold);
    }
  }
  if (k === "eden_mansion") {
    p.oval(861, 257, 112, 164, gold);
    p.oval(861, 257, 101, 153, "#958789");
    p.actor("bai_jin", 862, 426, 1.17, 1, 0, "inner");
    table(692, 373, 325);
    p.oval(844, 371, 58, 11, red);
    p.oval(862, 365, 10, 10, gold);
  }
  c.restore();
}
