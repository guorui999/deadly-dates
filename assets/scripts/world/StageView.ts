import {banana} from './FirstNight'
import {traffic} from "./Traffic"
import { dress } from "./SetDressing";
import { Painter, ink, paper, gold, red, names } from "../ui/Painter";
import { NarrativeEngine } from "../core/NarrativeEngine";
import { SceneManager } from "./SceneManager";
import { atmosphere } from "./HorrorAtmosphere";
import { MinigameBase } from "../minigames/MinigameBase";
import { LiveNpcActor } from "./LiveNpcActor";
import { allies } from "../core/GameState";
import { ids } from "../core/types";
// Adult height at mid depth, measured against table tops, seat heights and door jambs.
export const heightByScene:Record<string,number>={
apartment_day:374,apartment_night:356,apartment_powerout:335,elevator:389,
street_alley:287,office_floor:367,storage_room:342,hotel_motel:277,
bar_lounge:312,shen_mansion:314,school_cafe:302,red_rose_manor:359,
eden_mansion:331,shabby_motel:358}
const themes: Record<string, string> = {
  apartment_day: "#937264",
  apartment_night: "#473347",
  apartment_powerout: "#182037",
  street_alley: "#4c6074",
  school_cafe: "#233954",
  storage_room: "#484339",
  bar_lounge: "#652f42",
  office_floor: "#465465",
  red_rose_manor: "#69262c",
  eden_mansion: "#80735e",
  shabby_motel: "#514238",
  hotel_motel: "#344454",
  elevator: "#55444b",
  shen_mansion: "#54384b",
};
export function clue(label: string) {
  const clues: Record<string, string> = {
    "餐桌（四把椅）": "第四把椅子上，刻着一个夏字。",
    客厅碎瓷与菜汤: "汤已经凉了。瓷片下压着一枚戒指。",
    厨房案板与香蕉: "果皮上有一圈小小的牙印。安安昨晚没有吃完。",
    斑马线: "两道黑印从路边一直拖进巷口。",
    七张画稿: "纸背画着一只逃过一劫的猫。",
    蒙布古镜: "蒙布里，似乎有人在抓挠。",
    二楼画室紧闭房门: "有人用铅笔一遍遍写着，不是他。",
    暗巷落地镜: "镜子里少了我的影子。",
    玄关出门: "一双陌生的鞋尖朝着屋内。",
    醒酒茶: "杯底有灰白的沉淀。茶还没凉，杯沿却没有唇印。",
    欠条: "借款人陆沉。七十二万元整。下面挤着一行小字，医药费可以晚些再还。",
    梳妆镜: "背后的银漆剥落了，有一条裂纹刚好沿着脸颊向下延伸。",
    旧档案: "封条换过两次。许老师父亲签名的墨色，比日期新得多。",
    水桶: "水面飘着一小片鹅黄色的衣料。",
    酒单: "背面有一串手写的电话，最后四位是我的生日。",
    十把椅子: "第十把椅子的靠背上，刻着两个零。",
  };
  return clues[label] || label + " · 这里曾有人来过。";
}
function background(p: Painter, w: SceneManager) {
  const k = w.scene,
    c = p.c,
    theme = p.clean ? "#492530" : themes[k],
    street = ["street_alley", "school_cafe", "hotel_motel"].includes(k);
  const g = c.createLinearGradient(0, 0, 0, 720);
  g.addColorStop(0, ink);
  g.addColorStop(0.55, theme);
  g.addColorStop(1, "#090915");
  p.rect(0, 0, 1280, 720, g);
  if (!p.image(k + "_far", w.screen(0, "far"), 0, 1800, 720)) {
    p.oval(w.screen(954, "far"), 199, 85, 85, "#e0ae7a66");
    for (let j = 0; j < 26; j++) {
      const x = w.screen(j * 66, "far"),
        y = 169 + Math.sin(j * 547) * 71;
      p.rect(x, y, 64, 400, "#171829aa");
      for (let i = 0; i < 30; i++)
        if (Math.sin(i * j * 145) > 0.31)
          p.rect(
            x + (i % 3) * 18 + 7,
            y + 12 + Math.floor(i / 3) * 24,
            8,
            12,
            "#efbd8455",
          );
    }
  }
  if (p.image(k + "_mid", -w.camera, 0, w.layout.width, 720)) return;
  p.rect(0, 452, 1280, 268, "#171620");
  for (let i = 0; i < 15; i++) {
    const x = w.screen(i * 144);
    p.path([x, 452, x + (x - 640) * 0.67, 720], "#86706745", 2);
  }
  for (let i = 0; i < 7; i++) p.rect(0, 455 + i * i * 7, 1280, 2, "#94847a36");
  for (let i = 0; i < 7; i++) {
    const x = w.screen(i * 310);
    if (!street) {
      p.rect(x, 0, 310, 112, ink);
      p.rect(x, 110, 68, 336, theme);
      p.rect(x + 60, 110, 9, 340, ink);
      p.rect(x, 329, 310, 125, theme);
      p.rect(x, 326, 310, 9, ink);
      p.rect(x, 430, 310, 22, ink);
      for (let j = 1; j < 4; j++)
        p.rect(x + 65 + j * 60, 104, 4, 225, "#17121c");
      p.rect(x, 190, 310, 6, "#211923");
    } else {
      p.rect(x + 12, 140, 7, 314, ink);
      p.rect(x + 12, 134, 71, 8, ink);
      p.oval(x + 67, 145, 22, 7, gold);
    }
    const l = x + (street ? 67 : 180);
    p.rect(l - 2, 0, 4, 135, ink);
    p.path([l - 13, 119, l + 13, 119, l + 34, 151, l - 34, 151], ink);
    p.rect(l - 23, 151, 46, 4, gold);
    const light = c.createRadialGradient(l, 151, 4, l, 151, 305);
    light.addColorStop(0, "#fcd59c57");
    light.addColorStop(1, "#e2a36700");
    p.path([l - 25, 154, l + 25, 154, l + 169, 475, l - 169, 475], light);
    if (k === "storage_room" || k === "bar_lounge") {
      for (let j = 0; j < 4; j++) {
        p.rect(x, 213 + j * 65, 230, 7, ink);
        for (let b = 0; b < 5; b++)
          p.rect(
            x + 10 + b * 43,
            169 + j * 65,
            k === "bar_lounge" ? 17 : 40,
            44,
            b % 2 ? "#473136" : "#725646",
          );
      }
    }
    if (k === "office_floor") {
      p.rect(x + 84, 279, 127, 78, ink);
      p.rect(x + 89, 284, 117, 68, "#75a3a3");
      p.rect(x + 142, 355, 10, 32, ink);
      for (let b = 0; b < 6; b++)
        p.rect(x + 95, 293 + b * 8, 50 + (b % 3) * 16, 3, "#29445c");
    }
    if (k === "elevator") {
      p.rect(x, 111, 310, 340, "#534d58");
      p.rect(x + 151, 111, 6, 340, ink);
      p.rect(x + 125, 131, 63, 35, ink);
      p.text("14", x + 142, 149, 22, red);
    }
    if (k === "eden_mansion" || k === "shen_mansion") {
      p.rect(x + 22, 104, 42, 347, "#b09880");
      p.rect(x + 12, 106, 62, 26, paper);
      p.rect(x + 12, 420, 62, 26, paper);
    }
    if (k === "office_floor" || k === "bar_lounge") {
      p.rect(x, 378, 263, 23, "#37222b");
      p.rect(x + 17, 401, 15, 61, ink);
      p.rect(x + 235, 401, 15, 61, ink);
    }
  }
  if (street)
    for (let i = 0; i < 200; i++) {
      const x = (i * 771) % 1280,
        y = (i * 34 + p.t * 603) % 720;
      p.path([x, y, x - 6, y + 30], "#d4d6ff45", 1);
    }
}
export function world(
  p: Painter,
  w: SceneManager,
  e: NarrativeEngine,
  m: MinigameBase | null,
  explore: boolean,
  t: number,
  keys: Set<string>,
  hidePlayer=false,
) {
  const a = w.player,
    n = e.node,
    k = n.game,
    c = p.c;
  c.save();
  if (k === "drag" || k === "mirror") {
    const amp = k === "drag" && keys.size ? 7 : 2;
    c.translate(amp * Math.sin(t * 29), amp * Math.cos(t * 19));
    c.scale(1.015, 1.015);
  }
  const plates: Record<string, [string, number]> = {
    apartment_day: ["home", 0],
    apartment_night: ["home", 1],
    apartment_powerout: ["lift", 1],
    elevator: ["lift", 0],
    office_floor: ["office", 0],
    storage_room: ["office", 1],
    street_alley: ["street", 0],
    hotel_motel: ["street", 1],
    shen_mansion: ["luxury", 0],
    eden_mansion: ["luxury", 1],
    school_cafe: ["school", 0],
    shabby_motel: ["school", 1],
    bar_lounge: ["nightlife", 0],
    red_rose_manor: ["nightlife", 1],
  };
  const [plate, row] = plates[w.scene];
  const painted = p.backdrop(plate, row, -w.camera, -43, w.layout.width, 731);
  if (!painted) {
    background(p, w);
    dress(p, w, e.run.id);
  } else {
    const lamp = c.createRadialGradient(
      w.screen(a.x),
      388,
      42,
      w.screen(a.x),
      388,
      320,
    );
    lamp.addColorStop(0, "#f3e5b517");
    lamp.addColorStop(1, "#14131200");
    p.rect(0, 0, 1280, 720, lamp);
    if (w.scene === "apartment_night")
      p.rect(
        0,
        0,
        1280,
        720,
        "rgba(4,9,14," + (0.1 + 0.047 * Math.sin(t * 4)) + ")",
      );
    if (["street_alley", "school_cafe", "hotel_motel"].includes(w.scene))
      for (let i = 0; i < 240; i++) {
        const x = (i * 511.5 - w.camera * 0.35 + 1280) % 1280,
          y = (i * 47 + p.t * 720) % 720;
        p.path([x, y, x - 5, y + 26], "#cadade44", 1);
      }
  }
  if(e.run.id==='foot')banana(p,w.screen(a.x)+135,449,.2)
  if(e.run.id==='d2'&&e.run.flags.saw_spill)p.cel('spill',0,w.screen(845),592,58,300)
  if (explore)
    w.layout.hotspots.forEach((h, i) => {
      if (h.x === n.x) return;
      const x = w.screen(h.x);
      if (x > 96 && x < 1184 && Math.abs(a.x - h.x) < h.radius) {
        p.text("Q  " + h.label, x, 450, 17, paper, "center", true);
        p.hits.push({ key: "clue" + i, x: x - 110, y: 420, w: 220, h: 71 });
      } else if (Math.abs(a.x - h.x) < 220)
        p.oval(x, 481, 2 + Math.sin(t * 3), 2 + Math.sin(t * 3), gold);
    });
  if (k === "cover")
    for (let i = 0; i < 5; i++) {
      const x = w.screen(290 + 275 * i);
      if (i < e.run.mirrors_covered)
        p.path(
          [x - 41, 289, x + 45, 290, x + 68, 463, x - 66, 471],
          "#0c0c11ed",
        );
      else {
        p.oval(x, 371, 49, 86, "#a7d2d420");
        p.crack(x, 371, 49);
      }
    }
  if (k === "boss" && m) {
    const ghost = w.actors.find((v) => v.id === "cracked_ghost");
    if (ghost) {
      ghost.x = m.danger;
      ghost.depthY = m.lane;
    }
    const bai = w.actors.find((v) => v.id === "bai_jin");
    if (bai) {
      bai.x = m.danger + 42;
      bai.depthY = m.lane + 2;
    }
  }
  for (const b of [...w.actors, a].sort((l, r) => r.depthY - l.depthY)) {
    const actor = b instanceof LiveNpcActor,
      id = actor ? b.id : "lu_chen",
      x = w.screen(b.x),
      y = 782 - b.depthY;
    if(!actor&&hidePlayer)continue;
    if (x < -110 || x > 1400) continue;
    const s = w.scale(b.depthY, w.layout.walk_band_y)*heightByScene[w.scene]/256;
    const shadow = c.createRadialGradient(x, y, 0, x, y, 55);
    shadow.addColorStop(0, "#010303ae");
    shadow.addColorStop(1, "#01030300");
    c.save();
    c.translate(x, y);
    c.scale(1, 0.2);
    c.translate(-x, -y);
    p.rect(x - 56, y - 56, 112, 112, shadow);
    c.restore();
    const pose = actor && id===n.speaker&&!explore&&t<2.4&&k!=='breath'?'act':actor
      ? b.behavior === "knife_raise"
        ? "raise"
        : b.behavior === "chainsaw_charge"
          ? "saw"
          : id === "cracked_ghost"
            ? "inner"
            : "face"
      : "face";
    p.actor(
      id,
      x,
      y,
      s,
      b.face,
      b.vx,
      pose,
      b.roll
        ? Math.PI * 2 * (1 - b.roll / 0.35)
        : !actor && k === "drag"
          ? 0.31
          : 0,
    );
  }
  if(m?.danger&&(k==='car'||k==='truck'))traffic(p,w.screen(m.danger),k==='truck',t)
  if (!p.image(w.scene + "_near", w.screen(0, "near"), 0, 1980, 720)) {
    for (const j of [0, 1]) {
      const x = w.screen(j * (w.layout.width + 89), "near");
      const g = c.createLinearGradient(x - 136, 0, x + 136, 0);
      g.addColorStop(0, "#04080700");
      g.addColorStop(0.5, "#010304e6");
      g.addColorStop(1, "#04080700");
      p.rect(x - 136, 0, 272, 720, g);
    }
  }
  p.film();
  atmosphere(c, t, w.screen(a.x), k === "boss", e.run.mood);
  if (
    ["bed", "car", "scan", "pool", "table", "collar", "whisper"].includes(
      e.run.id,
    ) &&
    t < 2
  )
    p.image("event_" + e.run.id, 690, 124, 542, 304);
  if (k === "breath" && !keys.has("space")) {
    p.rect(0, 0, 1280, 345, "#03030af9");
    p.rect(0, 372, 1280, 348, "#03030af9");
  }
  if (k === "chain") {
    p.rect(0, 0, 1280, 720, "#06040a");
    for (let i = 0; i < 96; i++) {
      const v = Math.sin(i * 25 + t * 9) * (t % 3 < 1.4 ? 101 : 18);
      p.rect(160 + i * 10, 360 - v / 2, 5, v, red);
    }
  }
  if (e.run.id === "alley" || k === "mirror") p.crack(750, 290, 296);
  if (k === "car" && t < 2.8) {
    p.rect(791, 82, 458, 508, "#131321ef");
    p.text("糖霜    /   正在输入…", 837, 165, 24);
    p.wrap("学长，你过马路的时候也会看手机吗？", 840, 253, 321);
  }
  if (k === "coffee" || k === "cat") {
    const x = w.screen(m?.target || 560);
    p.oval(x, 494, 29 + Math.sin(t * 5) * 6, 8, gold);
    p.cel('props',k==='coffee'?0:1,x,492,k==='coffee'?62:93+2*Math.sin(t*4));
  }
  if (k === "boss") {
    const team = allies(e.run),
      i = ids.indexOf(team[Math.floor(t / 2) % team.length]);
    if (i >= 0)
      p.text(
        names[ids[i]] +
          " · " +
          [
            "护住孩子，劈开幻象",
            "砸碎走廊反光镜",
            "拉开楼道闸门",
            "交出证据，警灯亮起",
            "拦住公馆来人",
            "挡下裂面影",
          ][i],
        640,
        187,
        22,
        gold,
        "center",
      );
  }
  c.restore();
  if (explore || m?.target) {
    const h = w.target(n),
      x = w.screen(m?.target || h.x),
      near = m ? m.near() : h.near(a);
    const sx = Math.max(113, Math.min(1167, x));
    const yy = 532-heightByScene[w.scene]+Math.sin(t*3)*3;
    if (near) {
      p.path(
        [
          sx - 20,
          yy,
          sx - 8,
          yy - 8,
          sx + 6,
          yy - 8,
          sx + 20,
          yy,
          sx + 8,
          yy + 8,
          sx - 7,
          yy + 8,
        ],
        paper,
      );
      p.oval(sx, yy, 6, 7, ink);
      p.text(
        "E  " + (m ? "调查" : h.label),
        sx,
        yy - 27,
        17,
        paper,
        "center",
        true,
      );
      p.hits.push({ key: "e", x: sx - 87, y: yy - 51, w: 174, h: 342 });
    } else {
      p.oval(sx, yy, 3, 3, paper);
      p.oval(
        sx,
        yy,
        7 + Math.sin(t * 2) * 2,
        7 + Math.sin(t * 2) * 2,
        "#eae6cd44",
      );
    }
    if (explore && t < 5 && !p.touch)
      p.text(
        e.run.id === "d2"
          ? "A / D  行走     W / S  纵深     靠近按 E 调查     Tab  手机"
          : n.text.split("。")[0],
        640,
        651,
        19,
        "#d2caba",
        "center",
        true,
        900,
      );
  }
  if (m) {
    if (t < 3 && k !== "chain") {
      p.rect(198, 544, 889, 42, "#120c17e8");
      p.text(n.text, 642, 565, 18, paper, "center", false, 858);
    }
    p.text(m.hint, 640, 639, 22, paper, "center", true);
    p.text(
      Math.max(0, m.limit - m.t).toFixed(1) + " s",
      640,
      62,
      18,
      paper,
      "center",
    );
    p.rect(420, 83, 440 * (1 - m.t / m.limit), 1, red);
    if (k === "rhythm") {
      p.rect(260, 364, 760, 8, ink);
      p.rect(481, 358, 318, 20, "#6baa9b");
      p.oval(260 + m.value * 760, 368, 17, 17, paper);
    }
    if (k === "chain" || k === "breath")
      p.rect(312, 528, 6.56 * m.value, 12, red);
  }
}
