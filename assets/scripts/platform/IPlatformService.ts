export type BuildProfile = "STEAM_FULL" | "WECHAT_CLEAN";
export interface IPlatformService {
  readonly hasAd?: boolean;
  profile: BuildProfile;
  load(): string;
  save(s: string): void;
  unlock(id: string): void;
  reward(): Promise<boolean>;
}
export interface Wx {
  createWebAudioContext?(): AudioContext;
  createCanvas(): HTMLCanvasElement;
  createImage(): HTMLImageElement;
  getStorageSync(k: string): string;
  setStorageSync(k: string, s: string): void;
  createRewardedVideoAd(opts: { adUnitId: string }): {
    onClose(fn: (v: { isEnded: boolean }) => void): void;
    onError(fn: () => void): void;
    show(): Promise<void>;
    destroy(): void;
  };
}
declare global {
  var wx: Wx | undefined;
  var steamBridge:
    | undefined
    | { read(): string; write(s: string): void; unlock(id: string): void };
}
