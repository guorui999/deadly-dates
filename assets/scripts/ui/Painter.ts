import { atlas } from "./atlas";
import { manifest } from "../core/data";
import { configs } from "../core/types";
declare global {
  var sevenArt: Record<string, string> | undefined;
}
const paths: Record<string, string> = manifest;
export const names: Record<string, string> = {
  lu_chen: "陆沉",
  lu_anan: "陆安安",
  lu_zhixia: "陆知夏",
  cracked_ghost: "裂面女鬼",
  ...Object.fromEntries(
    Object.entries(configs).map(([k, v]) => [k, v.display_name]),
  ),
};
export const paper = "#efe2cf",
  red = "#e65248",
  gold = "#daad77",
  ink = "#0c0b12";
export class Painter {
  hits: { x: number; y: number; w: number; h: number; key: string }[] = [];
  images = new Map<string, HTMLImageElement | null>();
  audio?: AudioContext;
  buffers = new Map<string, AudioBuffer | null>();
  t = 0;
  clean = false;
  touch = !!globalThis.wx;
  status = false;
  artFailed = false;
  constructor(
    public c: CanvasRenderingContext2D,
    public root = "replacement/",
  ) {}
  art(name: string) {
    const k = "art:" + name;
    if (!this.images.has(k)) {
      const img = globalThis.wx ? globalThis.wx.createImage() : new Image();
      this.images.set(k, null);
      img.onload = () => this.images.set(k, img);
      img.onerror = () => {
        if (k === "art:cast") this.artFailed = true;
        this.images.set(k, null);
      };
      const file = name + (["cast","stride"].includes(name)?".png":name in atlas?".webp":".jpg");
      img.src = globalThis.wx
        ? "ink/" + name + ".webp"
        : globalThis.sevenArt?.[file] || "ink/" + file;
    }
    return this.images.get(k);
  }
  cel(name:string,index:number,x:number,feet:number,height:number,width=0,face=1){
    const sheets:Record<string,number[][]>=atlas,box=sheets[name]?.[index]
    if(!box)return false
    const img=this.art(name)
    if(!img)return false
    const [sx,sy,sw,sh]=box,w=width||height*sw/sh,c=this.c
    c.save();c.translate(x,feet);c.scale(face,1)
    c.drawImage(img,sx,sy,sw,sh,-w/2,-height,w,height)
    c.restore();return true
  }
  backdrop(
    name: string,
    row: number,
    x: number,
    y: number,
    w: number,
    h: number,
  ) {
    const a = this.art(name);
    if (!a) return false;
    this.c.drawImage(
      a,
      0,
      Math.round((a.height * row) / 2) + 2,
      a.width,
      Math.floor(a.height / 2) - 4,
      x,
      y,
      w,
      h,
    );
    return true;
  }
  film() {
    const c = this.c,
      t = this.t;
    const shade = c.createLinearGradient(0, 0, 0, 720);
    shade.addColorStop(0, "#010305ef");
    shade.addColorStop(0.19, "#03070715");
    shade.addColorStop(0.64, "#03070700");
    shade.addColorStop(0.85, "#03050693");
    shade.addColorStop(1, "#010303ff");
    this.rect(0, 0, 1280, 720, shade);
    for (let i = 0; i < 56; i++) {
      const x = (i * 137.8 + 25 * Math.sin(t * 0.26 + i)) % 1280,
        y = 570 - ((i * 49.71 + t * (2 + (i % 6))) % 490);
      this.oval(x, y, 0.4 + (i % 3) * 0.36, 0.5 + (i % 4) * 0.24, "#f5eed338");
    }
  }

  image(k: string, x: number, y: number, w: number, h: number) {
    if (
      this.clean &&
      (k.startsWith("event_") ||
        k.startsWith("ending_") ||
        k.endsWith("_inner") ||
        k.endsWith("_raise"))
    )
      k += "_clean";
    const img = this.images.get(k);
    if (img) {
      this.c.drawImage(img, x, y, w, h);
      return true;
    }
    if (img === undefined && paths[k]) {
      this.images.set(k, null);
      const a = globalThis.wx ? wx!.createImage() : new Image();
      a.onload = () => this.images.set(k, a);
      a.onerror = () => this.images.set(k, null);
      a.src = this.root + paths[k];
    }
    return false;
  }
  sound(k: string, f = 150, pan = 0) {
    if (
      typeof AudioContext === "undefined" &&
      !globalThis.wx?.createWebAudioContext
    )
      return;
    const a = (this.audio ??=
      globalThis.wx?.createWebAudioContext?.() ?? new AudioContext());
    if (a.state === "suspended") void a.resume();
    const gain = a.createGain(),
      now = a.currentTime;
    if (a.createStereoPanner) {
      const node = a.createStereoPanner();
      node.pan.value = pan;
      gain.connect(node).connect(a.destination);
    } else gain.connect(a.destination);
    const b = this.buffers.get(k);
    if (b) {
      const src = a.createBufferSource();
      src.buffer = b;
      src.connect(gain);
      src.start();
      return;
    }
    if (b === undefined && paths[k] && typeof fetch === "function") {
      this.buffers.set(k, null);
      fetch(this.root + paths[k])
        .then((r) => r.arrayBuffer())
        .then((v) => a.decodeAudioData(v))
        .then((v) => this.buffers.set(k, v))
        .catch(() => {});
    }
    const osc = a.createOscillator();
    osc.type = k === "saw" ? "sawtooth" : "sine";
    osc.frequency.value = f;
    osc.frequency.exponentialRampToValueAtTime(f * 0.48, now + 0.25);
    gain.gain.value = 0.085;
    gain.gain.exponentialRampToValueAtTime(0.001, now + 0.32);
    osc.connect(gain);
    osc.start();
    osc.stop(now + 0.35);
  }
  rect(
    x: number,
    y: number,
    w: number,
    h: number,
    color: string | CanvasGradient,
  ) {
    this.c.fillStyle = color;
    this.c.fillRect(x, y, w, h);
  }
  oval(x: number, y: number, w: number, h: number, color: string) {
    const c = this.c;
    c.fillStyle = color;
    c.beginPath();
    c.ellipse(x, y, w, h, 0, 0, Math.PI * 2);
    c.fill();
  }
  path(points: number[], color: string | CanvasGradient, width = 0) {
    const c = this.c;
    c.beginPath();
    c.moveTo(points[0], points[1]);
    for (let i = 2; i < points.length; i += 2)
      c.lineTo(points[i], points[i + 1]);
    if (width) {
      c.strokeStyle = color;
      c.lineWidth = width;
      c.stroke();
    } else {
      c.closePath();
      c.fillStyle = color;
      c.fill();
    }
  }
  text(
    s: string,
    x: number,
    y: number,
    size = 22,
    color = paper,
    align: CanvasTextAlign = "left",
    serif = false,
    max = 1250,
  ) {
    const c = this.c;
    c.fillStyle = color;
    c.textAlign = align;
    c.textBaseline = "middle";
    c.font =
      (serif ? "bold " : "") +
      size +
      "px " +
      (serif
        ? '"STSong","SimSun",serif'
        : '"Microsoft YaHei","PingFang SC",sans-serif');
    c.fillText(s, x, y, max);
  }
  wrap(s: string, x: number, y: number, w: number, size = 22, color = paper) {
    let line = "";
    for (const ch of s) {
      if (line.length * size >= w) {
        this.text(line, x, y, size, color);
        line = "";
        y += size * 1.45;
      }
      line += ch;
    }
    this.text(line, x, y, size, color);
    return y + size * 1.45;
  }
  button(
    key: string,
    label: string,
    x: number,
    y: number,
    w: number,
    h = 46,
    active = false,
  ) {
    this.rect(x, y, w, h, active ? "#932d32ed" : "#16151ef5");
    this.rect(x, y, w, 1, active ? red : "#93847788");
    this.rect(x, y, 3, h, active ? red : "#957c65");
    this.text(label, x + w / 2, y + h / 2, 20, paper, "center", false, w - 16);
    this.hits.push({ x, y, w, h, key });
  }
  hit(x: number, y: number) {
    return [...this.hits]
      .reverse()
      .find((b) => x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h)
      ?.key;
  }
  crack(x: number, y: number, r: number) {
    for (let i = 0; i < 9; i++) {
      const a = i * 0.698 + 0.2,
        b = Math.sin(a),
        d = Math.cos(a);
      this.path(
        [
          x,
          y,
          x + d * r * 0.35,
          y + b * r * 0.35,
          x + d * r * 0.43 + 9,
          y + b * r * 0.39 - 14,
          x + d * r,
          y + b * r,
        ],
        "#fbead989",
        1.3,
      );
    }
  }
  actor(
    id: string,
    x: number,
    y: number,
    z: number,
    face: number,
    v = 0,
    pose = "face",
    angle = 0,
  ) {
    const c = this.c,
      t = this.t,
      man = id === "lu_chen",
      ghost = id === "cracked_ghost",
      girl = id === "lu_anan",
      dark = pose === "inner" || ghost;
    const colors: Record<string, string> = {
      wife: "#955552",
      su_tang: "#425475",
      xia_xiaoman: "#d1a24b",
      shen_man: "#763b59",
      xu_qinghuan: "#47817d",
      ji_fei: "#ad2638",
      bai_jin: "#c2bbb3",
      zhou_wanqing: "#675d79",
      lu_anan: "#cc8768",
      lu_zhixia: "#60576d",
    };
    const cloth = this.clean ? "#4d252d" : colors[id] || "#364454",
      hair =
        id === "bai_jin" ? "#ab958e" : id === "ji_fei" ? "#491427" : "#16121e",
      skin = dark ? "#796065" : this.clean ? "#c0babb" : "#e7b89e";
    const walk = Math.sin(t * 10) * Math.min(1, Math.abs(v) / 90),
      s = z * (girl ? 0.68 : 1);
    c.save();
    c.translate(x, y);
    c.scale(face * s, s);
    c.translate(0, -93);
    c.rotate(angle);
    c.translate(0, 93);
    const moving = man && Math.abs(v) > 9,
      idx = [
        "lu_chen",
        "wife",
        "su_tang",
        "xia_xiaoman",
        "shen_man",
        "xu_qinghuan",
        "ji_fei",
        "bai_jin",
        "zhou_wanqing",
        "lu_anan",
        "lu_zhixia",
        "cracked_ghost",
      ].indexOf(id);
    const sheet = this.art(moving ? "stride" : "cast");
    const npcFrames:Record<string,[string,number]>={
      su_tang:['colleagues',0],xia_xiaoman:['colleagues',1],shen_man:['colleagues',2],xu_qinghuan:['colleagues',3],
      ji_fei:['visitors',0],bai_jin:['visitors',1],zhou_wanqing:['visitors',2],cracked_ghost:['visitors',3],
      lu_anan:['family',0],lu_zhixia:['family',1],wife:['family',2],lu_chen:['family',3]}
    const track=npcFrames[id]
    if(track&&(!man||pose==='act')&&pose!=='inner'&&pose!=='raise'){
      const [name,row]=track,walking=Math.abs(v)>6
      const special=pose==='act'||pose==='saw'&&!walking||!walking&&((t+idx*.73)%7<1.3)
      const stride=[0,1,2,1][Math.floor(t*Math.max(3,Math.abs(v)/20))%4]
      const frame=special?3:walking?stride:1
      const height=(man?256:girl?234:idx===5||idx===6?255:242)+Math.sin(t*2.1+idx)*1.3
      c.globalAlpha*=ghost?.8:.96
      if(this.cel(name,row*4+frame,0,ghost?-10+6*Math.sin(t*2):0,height)){c.restore();return}
    }
    if (
      this.image(
        id + "_" + (v && pose === "face" ? "walk" : pose),
        -66,
        -214,
        132,
        214,
      )
    ) {
      c.restore();
      return;
    }
    if (sheet && idx >= 0) {
      const frame = Math.floor(t * (Math.abs(v) > 240 ? 13 : 9)) % 6;
      const [sx, sy, sw, sh] = moving ? atlas.stride[frame] : atlas.cast[idx];
      const dh =
        (man ? 256 : girl ? 234 : idx === 5 || idx === 6 ? 255 : 242) +
        Math.sin(2.2 * t + idx * 2) * 1.25;
      const dw = (sw / sh) * dh;
      c.globalAlpha *= ghost ? 0.78 + 0.19 * Math.sin(t * 5) : 0.94;
      const lift = pose === "raise" ? Math.max(0, Math.sin(t * 2.094)) : 0;
      if (!man && v) c.translate(0, -Math.abs(walk) * 3);
      if (ghost) c.translate(0, -7 + Math.sin(t * 1.6) * 5);
      c.drawImage(sheet, sx, sy, sw, sh, -dw / 2, -dh, dw, dh);
      if (pose === "raise" && lift > 0.02) {
        c.save();
        c.translate(8, -152);
        c.rotate(-lift * 2.5);
        this.path([0, 0, 14, 34, 5, 59], "#765957", 12);
        this.oval(5, 59, 7, 9, "#c6a98d");
        this.path(
          [2, 65, 1, 53, 51, 48, 39, 59],
          this.clean ? "#721825" : "#ddd6c8",
        );
        c.restore();
      }
      if (pose === "saw") {
        this.rect(10, -120, 47, 23, "#7f3024");
        this.rect(56, -115, 73, 12, "#968e7f");
        for (let j = 0; j < 12; j++)
          this.rect(57 + j * 6, -117, 3, 4, "#aea493");
      }
      if (pose === "inner" && !ghost) {
        this.path(
          [3, -dh + 3, 8, -dh + 17, 1, -dh + 22, 9, -dh + 35],
          "#240e15",
          1.5,
        );
        this.oval(7, -dh + 19, 2, 1, red);
      }
      c.restore();
      return;
    }
    if (idx >= 0 && !this.artFailed) {
      c.restore();
      return;
    }
    for (const j of [-1, 1]) {
      const foot = j * (11 + walk * 18);
      this.path(
        [j * 9, -83, foot * 0.6 + 4, -41, foot, -7],
        j === 1 ? "#282331" : "#171624",
        man ? 17 : 12,
      );
      this.oval(foot + 3, -5, 11, 5, ink);
    }
    c.translate(0, Math.sin(t * 2) * 1.6 - Math.abs(walk) * 3);
    if (!man) {
      this.oval(-4, -150, 32, 54, hair);
      this.path(
        [-32, -164, -38 + 5 * Math.sin(t), -85, 22, -114, 26, -174],
        hair,
      );
    }
    this.path(
      [
        -24,
        -138,
        0,
        -146,
        23,
        -136,
        20,
        -108,
        man ? 22 : 36,
        -68,
        -32,
        -68,
        -19,
        -108,
      ],
      cloth,
    );
    this.path(
      [-24, -138, -14, -132, -10, -82, -28, -69, -32, -68, -19, -108],
      "#15112266",
    );
    this.path([-12, -141, 4, -114, 16, -141], "#ece0d5");
    if (id === "wife")
      this.path(
        [-14, -126, 12, -126, 15, -100, 28, -69, -26, -69, -13, -100],
        "#c3ae96",
      );
    this.path([-20, -130, -28, -99, -23 + walk * 14, -77], cloth, 13);
    this.oval(-23 + walk * 14, -76, 6, 8, skin);
    const lift = pose === "raise" ? Math.max(0, Math.sin(t * 2.094)) * 99 : 0;
    this.path(
      [18, -129, 32, -103 - lift * 0.48, 34 - walk * 12, -81 - lift],
      cloth,
      13,
    );
    this.oval(34 - walk * 12, -80 - lift, 6, 9, skin);
    if (pose === "raise") {
      this.path([36, -81 - lift, 46, -84 - lift, 40, -126 - lift], paper);
    }
    if (id === "ji_fei" && pose === "saw") {
      this.rect(28, -98, 42, 26, red);
      this.rect(70, -92, 59, 12, "#aaa29c");
      for (let j = 0; j < 10; j++) this.rect(71 + j * 6, -95, 3, 4, paper);
    }
    this.oval(1, -166, 28, 34, hair);
    this.oval(5, -163, 23, 28, skin);
    if (id === "shen_man") this.oval(-24, -194, 16, 16, hair);
    if (id === "xia_xiaoman") {
      this.oval(-30, -154, 12, 28, hair);
      this.oval(-29, -179, 6, 6, gold);
    }
    if (id === "xu_qinghuan") {
      this.oval(-25, -161, 13, 29, hair);
      this.rect(-29, -178, 14, 4, paper);
    }
    if (id === "lu_zhixia")
      this.path([-25, -187, 22, -184, 28, -167, -22, -165], hair);
    this.path(
      [
        -23, -153, -23, -184, 0, -199, 22, -187, 30, -166, 13, -180, 5, -170, 7,
        -181, -10, -164, -14, -145,
      ],
      hair,
    );
    if (!ghost || pose === "inner") {
      for (const j of [-5, 17]) {
        this.path([j - 6, -165, j + 5, -164, j + 7, -167], hair, 2);
        this.oval(j + 1, -163, 3, t % 4 < 0.14 ? 0.4 : 3.2, dark ? red : ink);
        if (id === "su_tang") {
          c.strokeStyle = "#bea690";
          c.lineWidth = 1;
          c.strokeRect(j - 8, -170, 18, 13);
        }
      }
      this.path(
        [2, -149, 9, -148, 14, dark || pose === "smile" ? -152 : -149],
        dark ? red : "#884446",
        1.6,
      );
    }
    if (dark) {
      this.path([0, -189, -6, -171, 7, -157, -3, -142], ink, 2);
      this.rect(-23, -169, 50, 7, "#1708148c");
      this.oval(16, -164, 3, 1.5, red);
    }
    c.restore();
  }
}
