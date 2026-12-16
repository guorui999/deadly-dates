import { WebLocalAdapter } from "./WebLocalAdapter";
export class SteamAdapter extends WebLocalAdapter {
  load() {
    try {
      return globalThis.steamBridge?.read() || super.load();
    } catch {
      return super.load();
    }
  }
  save(s: string) {
    super.save(s);
    globalThis.steamBridge?.write(s);
  }
  unlock(id: string) {
    super.unlock(id);
    globalThis.steamBridge?.unlock(id);
  }
}
