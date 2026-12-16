import { EventNode, layouts, RunState, ids } from "../core/types";
import { SideScrollPlayer } from "./SideScrollPlayer";
import { LiveNpcActor } from "./LiveNpcActor";
import { Parallax25DStage } from "./Parallax25DStage";
import { HotspotInteractable } from "./HotspotInteractable";
export class SceneManager extends Parallax25DStage {
  player = new SideScrollPlayer();
  actors: LiveNpcActor[] = [];
  scene = "";
  layout = layouts.apartment_night;
  load(n: EventNode, r: RunState) {
    const a = (this.layout = layouts[n.scene]),
      p = this.player;
    if (this.scene !== n.scene || n.game) {
      Object.assign(p, new SideScrollPlayer(), a.spawn);
    }
    this.scene = n.scene;
    if (n.game === "mirror") p.x = 620;
    if (n.game === "cover") p.x = 140;
    this.actors = a.npcs
      .filter(
        (v) =>
          !["lu_zhixia", "cracked_ghost", "ji_fei", "xia_xiaoman"].includes(
            v.npc_id,
          ) ||
          v.npc_id === n.speaker ||
          r.id === "cast",
      )
      .map(
        (v) =>
          new LiveNpcActor(
            v.npc_id,
            v.x,
            v.depthY,
            v.npc_id === "wife" && r.id !== "bed"
              ? "idle_face_player"
              : v.behavior,
          ),
      );
    if (n.speaker !== "lu_chen" && !this.actors.some((v) => v.id === n.speaker))
      this.actors.push(
        new LiveNpcActor(n.speaker, n.x || p.x + 215, 220, "idle_face_player"),
      );
    if (r.id === "d7" || r.id === "debt")
      this.actors.push(
        new LiveNpcActor("lu_anan", 798, 203, "idle_face_player"),
      );
    if (r.id === "scan" || r.id === "mirror")
      this.actors = this.actors.filter((v) => v.id !== "shen_man");
    if (r.id === "bar") this.actors = [];
    if (r.id === "cover") this.actors = [];
    if (r.id === "bed") this.actors[0].x = 790;
    if (r.id === "thanks") {
      this.actors[0].x = 1265;
      this.actors[0].face = 1;
    }
    if (r.id === "flash") {
      this.actors = this.actors.filter((v) => v.id !== "wife");
      this.actors[0].x = 923;
      this.actors[0].face = -1;
    }
    if (r.id === "d1" || r.id === "thanks" || r.id === "flash")
      this.actors[0].behavior = "idle_face_player";
    if (r.id === "hall")
      this.actors.push(
        new LiveNpcActor("su_tang", 940, 210, "idle_face_player"),
      );
    if (r.id === "boss")
      ids.slice(0, 6).forEach((k, i) => {
        if (r.npcs[k].hatred > 50 || r.npcs[k].state === "PACIFIED_ALLY")
          this.actors.push(
            new LiveNpcActor(
              k,
              390 + i * 161,
              255,
              k === "ji_fei" && r.flags.flee
                ? "chainsaw_charge"
                : "idle_face_player",
            ),
          );
      });
    if(!n.x&&!n.game&&n.day>1){
      const speaker=this.actors.find(b=>b.id===n.speaker)
      if(speaker){
        p.face=p.x>a.width-340?-1:1
        speaker.x=p.x+242*p.face
        speaker.face=-p.face
      }
    }
    this.track(r.id === "thanks" ? 880 : p.x, a.width);
  }
  target(n: EventNode) {
    const a = this.actors.find((v) => v.id === n.speaker);
    const h = this.layout.hotspots.find((v) => v.x === n.x);
    return new HotspotInteractable(
      h?.x ?? a?.x ?? n.x,
      h?.label ?? "交谈",
      h?.depthY ?? a?.depthY,
    );
  }
  update(dt: number, t: number, keys: Set<string>, n: EventNode, r: RunState) {
    const p = this.player;
    p.step(
      dt,
      keys,
      n.game,
      this.layout.width,
      this.layout.walk_band_y,
      r.mood,
    );
    for (const a of this.actors) a.step(dt, t, p.x);
    
    
    this.track(p.x, this.layout.width);
  }
}
