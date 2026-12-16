import { configs, ids, events, endings, RunState, Ending, Npc } from "./types";
export const clamp = (n: number, l = 0, h = 100) => Math.min(h, Math.max(l, n));
export const speedScale = (m: number) =>
  m >= 50 ? 1 : Math.max(0.45, 1 - 0.008 * (50 - m));
export const qteWindow = (b: number, r: RunState) =>
  b * speedScale(r.mood) * (0.75 + 0.25 * (r.vitality_current / 100));
export const vitalityMax = (d: number) =>
  Math.max(40, 100 - 12 * Math.max(0, d - 2));
export const deltaH = (h: number, d: number, trait: boolean) =>
  trait && ((d < 0 && h < 50) || (d > 0 && h >= 50)) ? Math.round(d * 1.25) : d;
export function emotion(id: string, n: Npc) {
  const c = configs[id],
    h = n.hatred,
    o = n.obsession;
  return !n.alive
    ? "VENGEFUL_GHOST"
    : !c.can_pacify
      ? c.initial_state
      : h >= c.lethal_threshold
        ? "LETHAL_HOSTILE"
        : o >= c.yandere_threshold
          ? "YANDERE_LOCKDOWN"
          : h <= c.ally_hatred_max && o < c.ally_obsession_max
            ? "PACIFIED_ALLY"
            : h < 60
              ? "WAVERING"
              : "DORMANT_FACADE";
}
export function refresh(r: RunState) {
  for (const k of ids) r.npcs[k].state = emotion(k, r.npcs[k]);
}
export function start(day = 1): RunState {
  const id = "d" + day;
  const r: RunState = {
    id,
    day,
    time_slot: events[id].time_slot,
    npcs: {},
    flags: { phone: day > 2 },
    mood: 50,
    vitality_current: vitalityMax(day),
    progress: 0,
    money: 120000,
    mirrors_covered: 0,
  };
  for (const [k, c] of Object.entries(configs))
    r.npcs[k] = {
      hatred: c.initial_hatred,
      obsession: c.initial_obsession,
      alive: true,
      state: c.initial_state,
    };
  refresh(r);
  return r;
}
export const allies = (r: RunState) =>
  ids.filter((k) => r.npcs[k].state === "PACIFIED_ALLY");
export function resolveEnding(r: RunState): Ending {
  const f = r.flags,
    a = allies(r).length,
    done = r.progress >= 100 && f.debt_paid;
  return endings[
    f.drank_sutang_coffee_day4
      ? 0
      : f.wore_baijin_collar_day6
        ? 1
        : f.killed_wanqing_day7
          ? 2
          : a === 6 && done && f.shattered_truth_mirror
            ? 3
            : a >= 4 && done
              ? 4
              : r.npcs.wife.hatred > 25 || !f.debt_paid
                ? 5
                : 6
  ];
}
export function effect(r: RunState, s: string) {
  const [key, h, o] = s.split(":"),
    v = Number(h),
    n = r.npcs[ids[Number(key)]];
  if (n) {
    n.hatred = clamp(n.hatred + deltaH(n.hatred, v, r.flags.trait_love_hate));
    n.obsession = clamp(n.obsession + Number(o || 0));
  } else if (key === "progress" || key === "mood") r[key] = clamp(r[key] + v);
  else if (key === "money") r.money += v;
  else {
    r.flags[key] = true;
    if (key === "lost") r.npcs.su_tang.alive = false;
    if (key === "obsession85") r.npcs.su_tang.obsession = 85;
    if (key === "mirrors") r.mirrors_covered = 5;
    if (key === "house_sold") r.money = 0;
  }
}
export function advance(r: RunState, i: number): string | number | null {
  const choice = events[r.id].choices[i];
  choice.effects.forEach((s) => effect(r, s));
  refresh(r);
  let to = choice.to;
  if (r.id === "invite" && r.flags.promise && to === "bar") {
    effect(r, "0:8");
    refresh(r);
  }
  if (to === "invite" && r.flags.angry) to = "ambush";
  if (to === "rain" && r.npcs.su_tang.obsession >= 100) to = "16";
  if (to === "finish") return resolveEnding(r);
  if (Number(to)) {
    const f = [
      "drank_sutang_coffee_day4",
      "wore_baijin_collar_day6",
      "killed_wanqing_day7",
    ][Number(to) - 16];
    if (f) r.flags[f] = true;
    return Number(to);
  }
  const next = events[to];
  if (!next) throw Error(r.id + " → " + to);
  if (r.day !== next.day) r.vitality_current = vitalityMax(next.day);
  r.day = next.day;
  r.id = to;
  r.time_slot = next.time_slot;
  return null;
}
export function copy(r: RunState): RunState {
  return {
    ...r,
    flags: { ...r.flags },
    npcs: Object.fromEntries(
      Object.entries(r.npcs).map(([k, v]) => [k, { ...v }]),
    ),
  };
}
