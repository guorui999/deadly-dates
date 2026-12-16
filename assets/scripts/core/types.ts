import * as d from "./data";
export type EventNode = typeof d.events_day1.thanks;
export const events: Record<string, EventNode> = {
  ...d.events_day1,
  ...d.events_day2,
  ...d.events_day3,
  ...d.events_day4,
  ...d.events_day5,
  ...d.events_day6,
  ...d.events_day7,
};
export const layouts: Record<
  string,
  typeof d.scene_layouts.scenes.apartment_day
> = d.scene_layouts.scenes;
export const configs: Record<string, typeof d.balance_npcs.npcs.wife> =
  d.balance_npcs.npcs;
export const ids = Object.keys(configs);
export const cards = Object.entries(d.death_cards.cards).sort(
  (a, b) => a[1].index - b[1].index,
);
export type MetaMemory = {
  loop_count: number;
  unlocked_deaths: number[];
  known_traps: string[];
  unlocked_endings: string[];
};
export type Npc = {
  hatred: number;
  obsession: number;
  alive: boolean;
  state: string;
};
export type RunState = {
  id: string;
  day: number;
  time_slot: string;
  npcs: Record<string, Npc>;
  flags: Record<string, boolean>;
  mood: number;
  vitality_current: number;
  progress: number;
  money: number;
  mirrors_covered: number;
};
export const endings = [
  "SPECIAL_END_01_BASEMENT_ETERNITY",
  "SPECIAL_END_02_DELICATE_HOUND",
  "DARK_LOOP_END_DOORFRAME_HEAD",
  "TRUE_END_SHATTERED_MIRROR_REBIRTH",
  "GOOD_END_DIGNIFIED_EXIT",
  "SPECIAL_END_03_BLOOD_MASK_FAMILY",
  "BAD_END_FINAL_NIGHT_CONSUMED",
] as const;
export type Ending = (typeof endings)[number];
