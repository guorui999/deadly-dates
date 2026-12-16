export enum Loop {
  CRISIS_MINIGAME,
  DEATH_CARD_LOOP,
  DIALOGUE_AVG,
  PHONE_UI,
  EXPLORATION,
}
export class PriorityStateMachine<T extends number> {
  constructor(public state: T) {}
  enter(next: T, context: { force?: boolean; allow_downgrade?: boolean } = {}) {
    if (next > this.state && !context.force && !context.allow_downgrade)
      return false;
    this.state = next;
    return true;
  }
}
export class GameLoopFSM extends PriorityStateMachine<Loop> {
  constructor() {
    super(Loop.EXPLORATION);
  }
}
