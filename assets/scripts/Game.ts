import { opening, openingCues, prologueSeconds, bedroom } from './world/FirstNight'
import {playFoley} from './world/Foley'
import {outcome, shotLength} from './world/Outcome'
import { NarrativeEngine } from "./core/NarrativeEngine";
import {
  events,
  cards,
  ids,
  endings,
  RunState,
  MetaMemory,
} from "./core/types";
import { copy, start, clamp, refresh } from "./core/GameState";
import { Loop } from "./core/PriorityStateMachine";
import { IPlatformService } from "./platform/IPlatformService";
import { evidence } from "./ui/Evidence";
import { Painter, ink, red, paper } from "./ui/Painter";
import { title } from "./ui/TitleScreen";
import { dialogue } from "./ui/DialogueOverlay";
import { PhoneUI } from "./ui/PhoneUI";
import { death } from "./ui/DeathCardOverlay";
import { gallery } from "./ui/DeathGalleryUI";
import { ending } from "./ui/EndingScreen";
import { debug } from "./ui/DebugOverlay";
import { hud } from "./ui/HudOverlay";
import { SceneManager } from "./world/SceneManager";
import { world, clue } from "./world/StageView";
import { MinigameBase } from "./minigames/MinigameBase";
import { BreathStealthGame } from "./minigames/BreathStealthGame";
import { CarDodgeGame } from "./minigames/CarDodgeGame";
import { PoisonCoffeeInspect } from "./minigames/PoisonCoffeeInspect";
import { StorageTrapScanGame } from "./minigames/StorageTrapScanGame";
import { MirrorEscapeGame } from "./minigames/MirrorEscapeGame";
import { CoverMirrorsGame } from "./minigames/CoverMirrorsGame";
import { ThemeSongRhythmGame } from "./minigames/ThemeSongRhythmGame";
import { FinalMirrorBossGame } from "./minigames/FinalMirrorBossGame";
const games: Record<
  string,
  | typeof BreathStealthGame
  | typeof CarDodgeGame
  | typeof PoisonCoffeeInspect
  | typeof StorageTrapScanGame
  | typeof MirrorEscapeGame
  | typeof CoverMirrorsGame
  | typeof ThemeSongRhythmGame
  | typeof FinalMirrorBossGame
> = {
  breath: BreathStealthGame,
  chain: BreathStealthGame,
  car: CarDodgeGame,
  truck: CarDodgeGame,
  coffee: PoisonCoffeeInspect,
  cat: PoisonCoffeeInspect,
  scan: StorageTrapScanGame,
  mirror: MirrorEscapeGame,
  cover: CoverMirrorsGame,
  rhythm: ThemeSongRhythmGame,
  boss: FinalMirrorBossGame,
};
function validRun(v: unknown): v is RunState {
  if (!v || typeof v !== "object") return false;
  const r: Partial<RunState> = v;
  return (
    typeof r.id === "string" &&
    Object.hasOwnProperty.call(events, r.id) &&
    events[r.id].day === r.day &&
    typeof r.time_slot === "string" &&
    [r.mood, r.vitality_current, r.money, r.progress, r.mirrors_covered].every(
      Number.isFinite,
    ) &&
    !!r.flags &&
    typeof r.flags === "object" &&
    ids.every((k) => {
      const n = r.npcs?.[k];
      return (
        n &&
        Number.isFinite(n.hatred) &&
        Number.isFinite(n.obsession) &&
        typeof n.alive === "boolean" &&
        typeof n.state === "string"
      );
    })
  );
}
function validMeta(v: unknown): v is MetaMemory {
  if (!v || typeof v !== "object") return false;
  const m: Partial<MetaMemory> = v;
  return (
    Number.isInteger(m.loop_count) &&
    Array.isArray(m.unlocked_deaths) &&
    m.unlocked_deaths.every((n) => Number.isInteger(n) && cards[n - 1]) &&
    Array.isArray(m.known_traps) &&
    m.known_traps.every((k) => typeof k === "string") &&
    Array.isArray(m.unlocked_endings) &&
    m.unlocked_endings.every((k) => endings.some((v) => v === k))
  );
}
export class Game {
  e = new NarrativeEngine();
  w = new SceneManager();
  phone = new PhoneUI();
  keys = new Set<string>();
  mini: MinigameBase | null = null;
  screen = "title";
  saved = false;
  dev = false;
  index = 0;
  t = 0;
  clock = 0;
  explore = false;
  note = "";
  notice = "";
  until = 0;
  lastCue = -1;
  shot: {choice:number,age:number,length:number}|null=null;
  look=0;
  constructor(
    public p: Painter,
    public platform: IPlatformService,
  ) {
    p.clean = platform.profile === "WECHAT_CLEAN";
    try {
      const raw = platform.load();
      if (raw) {
        const v: Record<string, unknown> = JSON.parse(raw);
        if (validMeta(v.meta)) this.e.meta = v.meta;
        if (validRun(v.run) && validRun(v.checkpoint)) {
          this.e.run = v.run;
          this.e.checkpoint = v.checkpoint;
          this.saved = true;
          if (
            (typeof v.result === "number" && cards[v.result - 1]) ||
            (typeof v.result === "string" &&
              endings.some((k) => k === v.result))
          )
            this.e.result = v.result;
        }
      }
    } catch {
      this.toast("存档读取失败");
    }
    this.e.bus.on("caught_checking_phone", () =>
      this.toast("被发现了 · 恨意上升，执念 +5"),
    );
  }
  toast(msg: string) {
    this.notice = msg;
    this.until = this.clock + 2.4;
  }
  persist() {
    try {
      this.platform.save(this.e.save());
      this.saved = true;
    } catch {
      this.toast("存档写入失败");
    }
  }
  begin(day: number) {
    this.e.run = start(day);
    this.e.checkpoint = copy(this.e.run);
    this.e.result = null;
    this.phone = new PhoneUI();
    this.enter();
  }
  enter() {
    const e = this.e,
      n = e.node;
    this.dev = false;
    this.note = "";
    this.keys.clear();
    this.t = 0;
    this.lastCue = -1;
    this.shot=null;this.look=0;
    e.phone = false;
    if (e.result !== null) {
      this.screen = typeof e.result === "number" ? "death" : "ending";
      this.persist();
      this.p.sound("glass", 560);
      this.w.player.step(0, this.keys, "dead", 1600, [170, 260], 50);
      this.platform.unlock(
        typeof e.result === "number" ? cards[e.result - 1][0] : e.result,
      );
      return;
    }
    this.screen = "play";
    this.w.load(n, e.run);
    this.explore = !!n.x;
    const G = games[n.game];
    this.mini = G ? new G(e.run, this.w.player) : null;
    this.sync();
    this.persist();
    if (n.game === "phone") this.toggle();
  }
  sync() {
    this.e.fsm.enter(
      this.mini
        ? Loop.CRISIS_MINIGAME
        : this.explore
          ? Loop.EXPLORATION
          : Loop.DIALOGUE_AVG,
      { force: true },
    );
  }
  choose(i: number) {
    const length=shotLength(this.e,i)
    if(length>0){this.shot={choice:i,age:0,length};this.keys.clear();return}
    this.e.choose(i);
    this.enter();
  }
  toggle() {
    const e = this.e;
    if (e.phone) {
      if (e.node.game === "phone") {
        if (
          !e.run.flags.phone ||
          ![1, 2, 3].every((v) => this.phone.seen.has(v))
        ) {
          this.toast("先解锁手机，依次打开三个账号");
          return;
        }
        this.choose(0);
        return;
      }
      e.phone = false;
      this.sync();
      return;
    }
    if (e.node.game === "phone") e.fsm.enter(Loop.EXPLORATION, { force: true });
    if (e.run.day < 2 || (!e.run.flags.phone && e.node.game !== "phone")) {
      this.toast("先在电梯里解锁手机");
      return;
    }
    this.phone.opened = this.clock;
    e.openPhone();
    if (e.result) this.enter();
  }
  down(k: string) {
    if (!k || this.keys.has(k)) return;
    this.keys.add(k);
    const e = this.e,
      r = e.run;
    if(this.shot)return
    if(!this.p.audio||this.screen!=='play'||e.run.day>1)this.p.sound("click",310);
    if (this.note) {
      this.note = "";
      return;
    }
    if (k === "h") {
      this.p.status = !this.p.status;
      return;
    }
    if (k === "f7" && !globalThis.wx) {
      this.p.clean = !this.p.clean;
      this.platform.profile = this.p.clean ? "WECHAT_CLEAN" : "STEAM_FULL";
      this.toast(this.platform.profile);
      return;
    }
    if (globalThis.wx && ["f7", "f8", "f9"].includes(k)) return;
    if (k === "f8") {
      this.dev = !this.dev;
      return;
    }
    if (this.dev) {
      if (/^[1-7]$/.test(k)) this.begin(+k);
      if (k === "u") r.flags.phone = true;
      if (k === "m") r.mood = clamp(r.mood + 10);
      if (k === "p") r.progress = clamp(r.progress + 10);
      if (k.startsWith("mod")) {
        const n = r.npcs[ids[+k[3]]],
          j = +k[4],
          key = j < 2 ? "hatred" : "obsession";
        n[key] = clamp(n[key] + (j % 2 ? 10 : -10));
        refresh(r);
      }
      return;
    }
    if (this.screen === "title") {
      if (k === "1" || k === "e" || k === "space") this.begin(1);
      if (k === "2" && this.saved) this.enter();
      if (k === "3") this.screen = "gallery";
      return;
    }
    if (this.screen === "gallery") {
      if (k.startsWith("card")) this.index = Number(k.slice(4));
      if (k === "a" || k === "d")
        this.index = (this.index + (k === "a" ? 26 : 1)) % 27;
    }
    if (
      this.screen === "death" &&
      k === "reward" &&
      typeof e.result === "number"
    ) {
      const card = cards[e.result - 1][1];
      void this.platform
        .reward()
        .then((ok) => {
          this.toast(ok ? card.dejavu_hint : "未获得提示");
          this.until = this.clock + 7;
        })
        .catch(() => this.toast("视频暂不可用"));
      return;
    }
    if (
      this.screen === "death" &&
      Number(e.result) >= 16 &&
      Number(e.result) <= 18 &&
      k === "end"
    ) {
      e.result = cards[Number(e.result) - 1][0];
      this.screen = "ending";
      return;
    }
    if (this.screen === "death" && ["e", "space"].includes(k)) {
      e.rewind();
      this.enter();
      return;
    }
    if (k === "escape" && !e.phone) {
      if (this.screen === "play") this.persist();
      this.screen = "title";
      return;
    }
    if (this.screen !== "play") return;
    if (k === "f9") {
      e.die(1);
      this.enter();
      return;
    }
    if (k === "tab" || k === "escape") {
      this.toggle();
      return;
    }
    if (e.phone) {
      this.phone.key(k, e);
      return;
    }
    if (this.mini) {
      this.mini.press(k);
      return;
    }
    if(e.node.game==='drag'){
if(this.t>=4.45&&this.t<6.21&&['e','space'].includes(k)&&!r.flags.tucked){
r.flags.tucked=true;playFoley(this.p,'cloth',.36)}
return}
    if (this.explore) {
      if (k === "q") {
        const idx = this.w.layout.hotspots.findIndex(
          (h) => Math.abs(this.w.player.x - h.x) < h.radius,
        );
        if (idx >= 0) k = "clue" + idx;
      }
      if (k.startsWith("clue")) {
        const h = this.w.layout.hotspots[Number(k.slice(4))];
        if (h) {
          if (Math.abs(this.w.player.x - h.x) < h.radius) this.note = h.label;
          else this.toast("靠近后调查");
          return;
        }
      }
      if (["space", "e"].includes(k)) {
        if (this.w.target(e.node).near(this.w.player)) {
          this.explore = false;
          this.sync();
        } else this.toast("再靠近一些");
      }
      return;
    }
    const i = k === "e" || k === "space" ? 0 : Number(k) - 1;
    if (e.node.choices[i]) this.choose(i);
  }
  up(k: string) {
    this.keys.delete(k);
  }
  tick(dt: number) {
    this.clock += dt;
    if (this.dev || this.note || this.screen !== "play") return;
    const e = this.e,
      n = e.node,
      m = this.mini;
    if (e.phone) {
      e.tick(dt);
      if (e.result) this.enter();
      if (!e.phone) this.persist();
      return;
    }
    if(this.shot){
const shot=this.shot,prev=shot.age
shot.age+=dt
const id=e.run.id
if(id==='thanks'||id==='bed'){
if(prev<.86&&shot.age>=.86)playFoley(this.p,'cloth')
if(prev<1.13&&shot.age>=1.13)playFoley(this.p,'impact')
}else if(prev===0)playFoley(this.p,id==='car'||id==='push'?'brake':'cloth')
if(id!=='bed'&&id!=='thanks'&&prev<.33&&shot.age>=.33&&Number(n.choices[shot.choice].to))playFoley(this.p,'impact')
if(shot.age>=shot.length){e.choose(shot.choice);this.enter()}
return}
    const prev=this.t
    this.t += dt;
    if(n.game==='drag'){
const held=this.keys.has('s')||this.keys.has('d')
this.look+=(Number(held)-this.look)*(1-Math.exp(-7*dt))
if(held&&this.t>2&&this.t<8)e.run.flags.saw_spill=true
openingCues(prev,this.t,e.run,(s,pan)=>playFoley(this.p,s,pan))}
    if(n.game==='car'||n.game==='truck'){
if(prev<1.7&&this.t>=1.7)playFoley(this.p,'engine',.8)
if(prev<2.52&&this.t>=2.52)playFoley(this.p,'brake',.32)}
if(n.game==='breath'){
for(const at of [.12,.62,1.12,1.62])if(prev<at&&this.t>=at)playFoley(this.p,'step',.6-at*.53)
for(const at of [3.2,6.2,9.2])if(prev<at&&this.t>=at)playFoley(this.p,'sigh',-.4)}
if(['alley','warning'].includes(e.run.id)&&prev<.8&&this.t>=.8)playFoley(this.p,'glass')

    if (this.explore || m || n.game === "drag")
      this.w.update(dt, this.t, this.keys, n, e.run);
    if (n.game === "drag" && this.t >= prologueSeconds) {
      this.choose(0);
      return;
    }
    if (n.seconds && this.t >= n.seconds) {
      this.choose(1);
      return;
    }
    if (m) {
      m.tick(dt, this.keys);
      if (m.result !== null) {
        this.choose(m.result);
        return;
      }
    }
    if(n.game==="drag")return;
    const beat = Math.floor(this.t * (n.game === "chain" ? 6 : 2));
    if (beat !== this.lastCue) {
      this.lastCue = beat;
      if (beat % 4 === 0 && !["chain", "rhythm"].includes(n.game))
        this.p.sound(
          n.game === "boss" ? "storm" : e.run.day === 4 ? "rain" : "night",
          [98, 110, 87, 73, 82, 98, 65, 73][(beat / 4) % 8],
        );
      if (n.game === "chain" && this.t % 3 < 1.4)
        this.p.sound("saw", 70 + (this.t % 3) * 88, Math.sin(this.t));
      else if (n.game === "rhythm" && beat % 2)
        this.p.sound("beat", [440, 330, 392, 294][Math.floor(beat / 2) % 4]);
      else if (m || n.seconds) this.p.sound("heart", 74);
      else if (Math.abs(this.w.player.vx) > 20) this.p.sound("step", 98);
    }
  }
  draw() {
    const p = this.p,
      e = this.e;
    p.hits = [];
    p.t = this.clock;
    p.rect(0, 0, 1280, 720, ink);
    switch (this.screen) {
      case "title":
        for(const k of ['drag','spill','sleep','wife','bedding','cast','family'])p.art(k)
        title(p, e.meta, this.saved);
        break;
      case "gallery":
        gallery(p, e.meta, this.index);
        break;
      case "death":
        death(p, Number(e.result));
        if (this.platform.hasAd)
          p.button("reward", "观看视频 · 获取提示", 80, 594, 302);
        if (Number(e.result) >= 16 && Number(e.result) <= 18)
          p.button("end", "已收录特殊结局 · 查看后日谈", 80, 441, 370);
        break;
      case "ending":
        ending(p, String(e.result));
        break;
      default:
        if(this.shot){outcome(p,this.w,e,this.mini,this.shot);break}
        if(e.node.game==='drag'){opening(p,this.t,e.run,this.keys,this.look);break}
        if(e.run.day===1){
          bedroom(p,e.run.id,this.t,this.keys.has('space'))
          if(this.mini){
            p.text(this.mini.hint,640,627,21,paper,'center',true)
            p.rect(340,660,600,2,'#706058');p.rect(340,659,this.mini.value*6,4,red)
            p.hits.push({key:'space',x:0,y:0,w:1280,h:720})
            break}
        }else world(p,this.w,e,this.mini,this.explore,this.t,this.keys);
        if (!this.mini && !this.explore)
          dialogue(p, e, e.node.seconds - this.t);
        hud(p, e, !!this.mini || this.explore, this.t);
        if (e.run.id === "flash") {
          p.rect(550, 140, 180, 335, "#080e13ee");
          p.rect(559, 151, 162, 309, "#183032");
          const digit = [0, 4, 1, 4][Math.floor(this.t * 1.6) % 4];
          for (let i = 0; i <= 9; i++) {
            const x = i ? 591 + ((i - 1) % 3) * 49 : 640,
              y = i ? 220 + Math.floor((i - 1) / 3) * 56 : 388;
            p.oval(x, y, 20, 20, i === digit ? "#9ac4b9" : "#46565a");
            p.text(String(i), x, y, 18, i === digit ? ink : paper, "center");
          }
        }
        if (e.phone) {
          p.hits = [];
          this.phone.draw(p, e);
        }
    }
    if (this.note) {
      p.hits = [];
      evidence(p, this.note, clue(this.note), e.run.day);
    }
    if (this.dev) {
      p.hits = [];
      debug(p, e);
    }
    if (this.clock < this.until) {
      p.rect(345, 86, 590, 55, ink);
      p.text(this.notice, 640, 114, 21, paper, "center");
    }
    if (p.clean) {
      for (let i = 0; i < 720; i += 5) p.rect(0, i, 1280, 1, "#05050b40");
      p.rect(0, Math.floor(this.clock * 126) % 720, 1280, 3, "#ce2e3544");
    }
  }
}
export function normalize(k: string) {
  return (
    (
      {
        arrowleft: "a",
        arrowright: "d",
        arrowup: "w",
        arrowdown: "s",
        " ": "space",
        enter: "e",
      } as Record<string, string>
    )[k.toLowerCase()] || k.toLowerCase()
  );
}
