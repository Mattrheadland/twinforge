// Speed readout numbers (Settings > Speed readout, or add ?fps to the address). Pure: no DOM, no three.js,
// so test/perf-meter.test.mjs can feed it made-up frame times.
//
// It keeps the last WINDOW_MS of frame times and reports what a grown-up needs to judge "smooth":
//   fps    average frames per second over the window
//   worst  the longest single frame (ms): one long frame is a visible hitch
//   slow   share of frames over 33 ms (slower than 30 fps), in percent
//   p95    95% of frames were this fast or faster (ms)
// Frames over STALL_MS (a hidden tab, a pause, loading) are left out so they don't drown the number.
// The budget the numbers are judged against is in docs/PERFORMANCE_BUDGET.md.

export const WINDOW_MS = 10000;
export const STALL_MS = 250;
export const SLOW_MS = 1000 / 30;

// The written budget (docs/PERFORMANCE_BUDGET.md). target: what we aim for; floor: never worse than this.
export const BUDGET = {
  target: { fps: 58, worst: 50, slow: 1 },
  floor: { fps: 30, worst: 100, slow: 5 },
};

export class PerfMeter {
  constructor({ windowMs = WINDOW_MS, stallMs = STALL_MS } = {}) {
    this.windowMs = windowMs;
    this.stallMs = stallMs;
    this.reset();
  }

  reset() {
    this.times = [];
    this.sum = 0;
    this.total = 0; // every counted frame since reset (for "seconds measured")
    this.totalMs = 0;
  }

  // ft: ms since the last frame
  add(ft) {
    if (!(ft > 0) || ft >= this.stallMs) return;
    this.times.push(ft);
    this.sum += ft;
    this.total++;
    this.totalMs += ft;
    while (this.sum > this.windowMs && this.times.length > 1) this.sum -= this.times.shift();
  }

  stats() {
    const n = this.times.length;
    if (!n) return { fps: 0, worst: 0, slow: 0, p95: 0, frames: 0, seconds: 0 };
    const sorted = [...this.times].sort((a, b) => a - b);
    const slowN = sorted.length - lowerBound(sorted, SLOW_MS + 1e-9);
    return {
      fps: Math.round((n * 1000) / this.sum),
      worst: Math.round(sorted[n - 1]),
      slow: Math.round((slowN / n) * 1000) / 10,
      p95: Math.round(sorted[Math.min(n - 1, Math.floor(n * 0.95))]),
      frames: n,
      seconds: Math.round(this.totalMs / 1000),
    };
  }
}

function lowerBound(a, x) {
  let lo = 0, hi = a.length;
  while (lo < hi) {
    const m = (lo + hi) >> 1;
    if (a[m] < x) lo = m + 1;
    else hi = m;
  }
  return lo;
}

// 'good' (meets the target), 'ok' (between the floor and the target) or 'slow' (below the floor).
// An even 30 fps with no hitches is the screen itself running at 30 (iPhone Low Power Mode), not the game
// falling behind; it still reads 'ok', and the readout says so.
export function grade(s, budget = BUDGET) {
  if (!s || !s.frames) return 'none';
  const { target: t, floor: f } = budget;
  if (s.fps >= t.fps && s.worst <= t.worst && s.slow <= t.slow) return 'good';
  if (s.fps >= f.fps && s.worst <= f.worst && s.slow <= f.slow) return 'ok';
  return 'slow';
}

// "1,234,567" -> "1.23M", "45,600" -> "45.6k"
export function short(n) {
  if (!Number.isFinite(n)) return '?';
  if (n >= 1e6) return (n / 1e6).toFixed(2).replace(/\.?0+$/, '') + 'M';
  if (n >= 1e3) return (n / 1e3).toFixed(1).replace(/\.0$/, '') + 'k';
  return String(Math.round(n));
}
