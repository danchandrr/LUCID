// CSS hex (#rgb, #rrggbb, #rrggbbaa) -> [0xRRGGBB, alpha], cached.
const cache = new Map<string, [number, number]>();

export function hex(css: string): [number, number] {
  let v = cache.get(css);
  if (v) return v;
  let s = css.replace('#', '');
  if (s.length === 3 || s.length === 4) s = [...s].map(c => c + c).join('');
  const rgb = parseInt(s.slice(0, 6), 16);
  const a = s.length === 8 ? parseInt(s.slice(6, 8), 16) / 255 : 1;
  v = [rgb, a];
  cache.set(css, v);
  return v;
}

export const PALETTE = {
  bg: '#14102a',
  bar: '#1d1838',
  line: '#352d63',
  ink: '#efe9ff',
  mute: '#a99fd6',
  cast: '#8fb0ff',
  shaper: '#ffd166',
  payoff: '#ff86b0',
  luc: '#b59cff',
  card: '#2b2452',
};

export const KIND_COLOR: Record<string, string> = {
  cast: PALETTE.cast,
  shaper: PALETTE.shaper,
  payoff: PALETTE.payoff,
};

export const FONT = 'Quicksand, system-ui, sans-serif';
