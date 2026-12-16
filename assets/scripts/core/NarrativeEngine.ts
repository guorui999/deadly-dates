import { events, cards, MetaMemory, ids } from "./types";
import {
  advance,
  start,
  copy,
  resolveEnding,
  effect,
  refresh,
} from "./GameState";
import { EventBus } from "./EventBus";
import { GameLoopFSM, Loop } from "./PriorityStateMachine";
function add<T>(a: T[], v: T) {
  if (!a.includes(v)) a.push(v);
}
export class NarrativeEngine {
  run = start();
  checkpoint = copy(this.run);
  meta: MetaMemory = {
    loop_count: 0,
    unlocked_deaths: [],
    known_traps: [],
    unlocked_endings: [],
  };
  fsm = new GameLoopFSM();
  bus = new EventBus<{ caught_checking_phone: string }>();
  result: string | number | null = null;
  phone = false;
  elapsed = 0;
  get node() {
    return events[this.run.id];
  }
  get hint() {
    return this.node.choices
      .map((c) => cards[Number(c.to) - 1]?.[1])
      .find((c) => c && this.meta.known_traps.includes(c.trap_id))?.dejavu_hint;
  }
  choose(i: number) {
    const old = this.run.time_slot;
    this.result = advance(this.run, i);
    if (typeof this.result === "number") this.die(this.result);
    else if (this.result) add(this.meta.unlocked_endings, this.result);
    else if (
      old !== this.run.time_slot &&
      !["ambush", "ghost"].includes(this.run.id) &&
      !(this.run.id === "follow" && this.run.flags.angry)
    )
      this.checkpoint = copy(this.run);
  }
  die(n: number) {
    this.result = n;
    this.meta.loop_count++;
    add(this.meta.unlocked_deaths, n);
    add(this.meta.known_traps, cards[n - 1][1].trap_id);
    if (n >= 16 && n <= 18) add(this.meta.unlocked_endings, cards[n - 1][0]);
    this.fsm.enter(Loop.DEATH_CARD_LOOP, { force: true });
  }
  rewind() {
    this.result = null;
    this.run = copy(this.checkpoint);
    this.phone = false;
  }
  openPhone() {
    if (
      !this.fsm.enter(Loop.PHONE_UI, {
        allow_downgrade:
          this.node.allow_sneak_phone && this.fsm.state === Loop.DIALOGUE_AVG,
      })
    )
      return;
    this.elapsed = 0;
    this.phone = true;
    this.tick(0);
  }
  tick(dt: number) {
    if (!this.phone || !this.node.allow_sneak_phone) return;
    this.elapsed += dt;
    if (this.elapsed > 4 || this.node.wife_watching) {
      this.phone = false;
      const id = this.node.speaker;
      effect(this.run, ids.indexOf(id) + ":15:5");
      refresh(this.run);
      this.fsm.enter(Loop.DIALOGUE_AVG);
      this.bus.emit("caught_checking_phone", id);
      if (this.node.wife_watching) this.die(21);
    }
  }
  get ending() {
    return resolveEnding(this.run);
  }
  save() {
    return JSON.stringify({
      run: this.run,
      checkpoint: this.checkpoint,
      meta: this.meta,
      result: this.result,
    });
  }
}
