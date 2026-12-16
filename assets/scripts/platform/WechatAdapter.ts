import { Wx, IPlatformService, BuildProfile } from "./IPlatformService";
export class WechatAdapter implements IPlatformService {
  profile: BuildProfile = "WECHAT_CLEAN";
  constructor(
    private api: Wx,
    private unit: string,
  ) {}
  get hasAd() {
    return !!this.unit;
  }
  load() {
    return this.api.getStorageSync("seven-v1") || "";
  }
  save(s: string) {
    this.api.setStorageSync("seven-v1", s);
  }
  unlock(id: string) {
    this.api.setStorageSync("seven-" + id, "1");
  }
  async reward() {
    if (!this.unit) return false;
    return new Promise<boolean>((resolve) => {
      const ad = this.api.createRewardedVideoAd({ adUnitId: this.unit });
      const finish = (ok: boolean) => {
        ad.destroy();
        resolve(ok);
      };
      ad.onClose((v) => finish(v?.isEnded === true));
      ad.onError(() => finish(false));
      ad.show().catch(() => finish(false));
    });
  }
}
