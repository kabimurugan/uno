/** Simple sliding-window rate limiter per key. */
export class RateLimit {
  private readonly hits = new Map<string, number[]>();

  constructor(
    private readonly limit: number,
    private readonly windowMs: number,
  ) {}

  allow(key: string): boolean {
    const now = Date.now();
    const cutoff = now - this.windowMs;
    const list = (this.hits.get(key) ?? []).filter((t) => t > cutoff);
    if (list.length >= this.limit) {
      this.hits.set(key, list);
      return false;
    }
    list.push(now);
    this.hits.set(key, list);
    return true;
  }

  prune(): void {
    const cutoff = Date.now() - this.windowMs;
    for (const [key, list] of this.hits) {
      const next = list.filter((t) => t > cutoff);
      if (next.length === 0) this.hits.delete(key);
      else this.hits.set(key, next);
    }
  }
}
