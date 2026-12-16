import { IPlatformService, BuildProfile } from "./IPlatformService";
export class WebLocalAdapter implements IPlatformService {
  profile: BuildProfile = "STEAM_FULL";
  load() {
    return localStorage.getItem("seven-v1") || "";
  }
  save(s: string) {
    localStorage.setItem("seven-v1", s);
  }
  unlock(id: string) {
    localStorage.setItem("seven-" + id, "1");
  }
  async reward() {
    return false;
  }
}
