import {
  _decorator,
  Component,
  Node,
  Sprite,
  SpriteFrame,
  Texture2D,
  UITransform,
  input,
  Input,
  EventKeyboard,
  EventTouch,
  view,
  ResolutionPolicy,
  Vec3,
  KeyCode,
} from "cc";
import { Game, normalize } from "./Game";
import { Painter } from "./ui/Painter";
import { WebLocalAdapter } from "./platform/WebLocalAdapter";
import { SteamAdapter } from "./platform/SteamAdapter";
import { WechatAdapter } from "./platform/WechatAdapter";
const { ccclass, property } = _decorator;
@ccclass("GameRoot")
export class GameRoot extends Component {
  @property adUnitId = "";
  @property assetRoot = "replacement/";
  private game?: Game;
  private texture = new Texture2D();
  private frame = new SpriteFrame();
  private touches = new Map<number, string>();
  private surface?: HTMLCanvasElement;
  onLoad() {
    view.setDesignResolutionSize(1280, 720, ResolutionPolicy.SHOW_ALL);
    const api = globalThis.wx;
    const surface = (this.surface = api
      ? api.createCanvas()
      : document.createElement("canvas"));
    surface.width = 1280;
    surface.height = 720;
    const context = surface.getContext("2d");
    if (!context) throw Error("2D canvas unavailable");
    const platform = api
      ? new WechatAdapter(api, this.adUnitId)
      : globalThis.steamBridge
        ? new SteamAdapter()
        : new WebLocalAdapter();
    this.game = new Game(new Painter(context, this.assetRoot), platform);
    this.texture.reset({
      width: 1280,
      height: 720,
      format: Texture2D.PixelFormat.RGBA8888,
    });
    this.frame.texture = this.texture;
    const screen = new Node("Stage");
    screen.layer = this.node.layer;
    this.node.addChild(screen);
    const sprite = screen.addComponent(Sprite);
    sprite.sizeMode = Sprite.SizeMode.CUSTOM;
    sprite.spriteFrame = this.frame;
    const ui = screen.getComponent(UITransform);
    ui?.setContentSize(1280, 720);
    screen.on(Node.EventType.TOUCH_START, (v: EventTouch) => {
      if (
        this.game &&
        typeof navigator !== "undefined" &&
        /Android|iPhone|iPad/.test(navigator.userAgent)
      )
        this.game.p.touch = true;
      const pos = v.getUILocation(),
        local = ui?.convertToNodeSpaceAR(new Vec3(pos.x, pos.y));
      if (!local || !this.game) return;
      const k = this.game.p.hit(local.x + 640, 360 - local.y);
      if (k) {
        this.touches.set(v.getID() ?? 0, k);
        this.game.down(k);
      }
    });
    const release = (v: EventTouch) => {
      const id = v.getID() ?? 0;
      this.game?.up(this.touches.get(id) || "");
      this.touches.delete(id);
    };
    screen.on(Node.EventType.TOUCH_END, release);
    screen.on(Node.EventType.TOUCH_CANCEL, release);
    input.on(Input.EventType.KEY_DOWN, this.down, this);
    input.on(Input.EventType.KEY_UP, this.up, this);
  }
  private key(e: EventKeyboard) {
    const k = e.keyCode;
    if (k === KeyCode.SHIFT_RIGHT) return "shift";
    const map: Record<number, string> = {
      9: "tab",
      8: "backspace",
      13: "e",
      16: "shift",
      27: "escape",
      32: "space",
      37: "a",
      38: "w",
      39: "d",
      40: "s",
      118: "f7",
      119: "f8",
      120: "f9",
    };
    return map[k] || normalize(String.fromCharCode(k));
  }
  private down(e: EventKeyboard) {
    this.game?.down(this.key(e));
  }
  private up(e: EventKeyboard) {
    this.game?.up(this.key(e));
  }
  update(dt: number) {
    if (this.surface && this.game) {
      this.game.tick(Math.min(0.1, dt));
      this.game.draw();
      this.texture.uploadData(this.surface);
    }
  }
  onDestroy() {
    input.off(Input.EventType.KEY_DOWN, this.down, this);
    input.off(Input.EventType.KEY_UP, this.up, this);
    this.frame.destroy();
    this.texture.destroy();
  }
}
