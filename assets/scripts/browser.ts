import { Game, normalize } from "./Game";
import { Painter } from "./ui/Painter";
import { SteamAdapter } from "./platform/SteamAdapter";
import { WebLocalAdapter } from "./platform/WebLocalAdapter";
export function mount(canvas: HTMLCanvasElement) {
  const ctx = canvas.getContext("2d");
  if (!ctx) throw Error("Canvas unavailable");
  const g = new Game(
    new Painter(ctx),
    globalThis.steamBridge ? new SteamAdapter() : new WebLocalAdapter(),
  );
  const touches = new Map<number, string>();
  canvas.onpointerdown = (e) => {
    g.p.touch = e.pointerType === "touch";
    const r = canvas.getBoundingClientRect(),
      k = g.p.hit(
        ((e.clientX - r.x) * 1280) / r.width,
        ((e.clientY - r.y) * 720) / r.height,
      );
    if (k) {
      canvas.setPointerCapture(e.pointerId);
      touches.set(e.pointerId, k);
      g.down(k);
    }
  };
  canvas.onpointerup = canvas.onpointercancel = (e) => {
    g.up(touches.get(e.pointerId) || "");
    touches.delete(e.pointerId);
  };
  window.onkeydown = (e) => {
    g.p.touch = false;
    if (e.ctrlKey || e.metaKey) return;
    e.preventDefault();
    if (!e.repeat) g.down(normalize(e.key));
  };
  window.onkeyup = (e) => g.up(normalize(e.key));
  window.onblur = () => g.keys.clear();
  let last = performance.now();
  function frame(now: number) {
    g.tick(Math.min(0.1, (now - last) / 1000));
    last = now;
    g.draw();
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
}
