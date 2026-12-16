export class EventBus<T extends object> {
  private listeners: { [K in keyof T]?: Set<(value: T[K]) => void> } = {};
  on<K extends keyof T>(k: K, fn: (value: T[K]) => void) {
    const set = (this.listeners[k] ??= new Set());
    set.add(fn);
    return () => set.delete(fn);
  }
  emit<K extends keyof T>(k: K, value: T[K]) {
    this.listeners[k]?.forEach((fn) => fn(value));
  }
}
