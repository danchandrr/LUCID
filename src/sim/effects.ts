// Card behavior registry, keyed by card id (design/cards.json) and Dreamform id.
// Ported from reference/feel-test-v2.html. Adding a card means adding an entry here
// and a row in cards.json; the Loop engine never changes.
// `k` is strength (1, or 0.6 for an Echo repeat). `o` is the origin point (the Sleeper,
// a Mirror Step reflection, or an inverted Mirror Step's target).

import type { CardEvent, CardId, FormId } from '../loop';
import type { CastResult, Pt } from './types';
import type { World } from './world';

export type CastFn = (w: World, inv: boolean, k: number, o: Pt) => CastResult | null;
export type PayoffFn = (w: World, inv: boolean, k: number, ev: CardEvent) => void;
export type FormFn = (w: World, o: Pt) => CastResult | null;

const dist = (a: Pt, b: Pt) => Math.hypot(a.x - b.x, a.y - b.y);
const at = (p: Pt): Pt => ({ x: p.x, y: p.y });

// ================= CASTS =================
export const CASTS: Record<CardId, CastFn> = {
  moth_swarm(w, inv, k, o) {
    if (inv) {
      for (let a = 0; a < 4; a++) w.orbs.push({ kind: 'moth', a: a * 1.57, t: 3, dmg: 6 * k, rad: 44, hp: 1, x: w.P.x, y: w.P.y });
      return null;
    }
    const tg: NonNullable<ReturnType<World['nearest']>>[] = [];
    for (let a = 0; a < 3; a++) {
      const t = w.nearest(o, e => e.exp > 0 && !tg.includes(e)) || w.nearest(o, e => !tg.includes(e)) || w.nearest(o);
      if (t) tg.push(t);
      const ang = w.rnd(0, 6.28);
      w.proj.push({ kind: 'moth', x: o.x, y: o.y, vx: Math.cos(ang) * 120, vy: Math.sin(ang) * 120, t: 3, hit: new Set(), dmg: 8 * k, r: 4, col: '#fff3b0', home: t || null });
    }
    return { target: tg[0] || null, point: tg[0] ? at(tg[0]) : o, affected: tg };
  },

  rain(w, inv, k, o) {
    if (inv) {
      const wet = w.enemies.filter(e => w.live(e) && e.wet > 0 && dist(e, o) < 240);
      if (!wet.length) { w.pop(w.P.x, w.P.y - 26, 'nothing soaked to boil', '#9fb6ff'); return null; }
      wet.forEach(e => { e.wet = 0; w.hurt(e, 14 * k); w.part(e.x, e.y, '#e6e6f0', 60, 6); });
      return { target: wet[0], point: at(wet[0]), affected: wet };
    }
    const t = w.nearest(o), pt = t ? at(t) : o;
    const hit = w.within(pt, 110);
    hit.forEach(e => (e.wet = 4));
    w.zones.push({ type: 'rain', x: pt.x, y: pt.y, r: 110, t: 1.2, max: 1.2 });
    return { target: t, point: pt, affected: hit };
  },

  frost(w, inv, k, o) {
    if (inv) {
      const f = w.enemies.filter(e => w.live(e) && e.fr > 0 && dist(e, o) < 260);
      if (!f.length) { w.pop(w.P.x, w.P.y - 26, 'nothing frozen to shatter', '#bfe9ff'); return null; }
      f.forEach(e => { e.fr = 0; w.hurt(e, 22 * k); w.part(e.x, e.y, '#bfe9ff', 130, 10); });
      return { target: f[0], point: at(f[0]), affected: f };
    }
    const hit = w.within(o, 110);
    hit.forEach(e => { e.chill = 2; if (e.wet > 0) { e.wet = 0; e.fr = 1.5; } w.hurt(e, 3 * k); });
    w.rings.push({ x: o.x, y: o.y, r: 110, t: 0.35, col: '#bfe9ff' });
    return { target: hit[0] || null, point: o, affected: hit };
  },

  lamp(w, inv, k, o) {
    if (inv) { w.P.hidden = Math.max(w.P.hidden, 1.5 * k); w.pop(w.P.x, w.P.y - 26, 'hidden', '#8a80b8'); return null; }
    const t = w.nearest(o), pt = t ? at(t) : o;
    const hit = w.within(pt, 130);
    hit.forEach(e => (e.exp = 3));
    w.zones.push({ type: 'light', x: pt.x, y: pt.y, r: 130, t: 0.8, max: 0.8 });
    return { target: t, point: pt, affected: hit };
  },

  falling_piano(w, inv, k, o) {
    const t = w.nearest(o);
    if (!t) { w.pop(w.P.x, w.P.y - 26, 'no target', '#e8e0ff'); return null; }
    const pt = at(t);
    if (inv) {
      const hit = w.within(pt, 60);
      hit.forEach(e => { e.air = 1.2; w.hurt(e, 10 * k); });
      w.rings.push({ x: pt.x, y: pt.y, r: 60, t: 0.35, col: '#e8e0ff' });
      return { target: t, point: pt, affected: hit };
    }
    w.pianos.push({ x: pt.x, y: pt.y, t: 0.4, max: 0.4, dmg: 30 * k, r: 55 });
    return { target: t, point: pt, affected: w.within(pt, 55) };
  },

  mirror_step(w, inv, _k, _o) {
    const P = w.P;
    if (inv) { w.originT = true; w.pop(P.x, P.y - 26, 'next Cast fires from its target', '#cfd8ff'); return null; }
    const m = Math.hypot(P.fx, P.fy) || 1;
    w.origin = { x: w.clampX(P.x + P.fx / m * 130), y: w.clampY(P.y + P.fy / m * 130) };
    w.refl = { ...w.origin };
    w.part(w.origin.x, w.origin.y, '#cfd8ff', 60, 8);
    return null;
  },

  updraft(w, inv, k, o) {
    if (inv) {
      const a = w.enemies.filter(e => w.live(e) && e.air > 0);
      if (!a.length) { w.pop(w.P.x, w.P.y - 26, 'nothing airborne', '#cfe'); return null; }
      a.forEach(e => { e.air = 0; e.pin = 1.5; w.hurt(e, 8 * k); });
      w.shake = 0.15;
      return { target: a[0], point: at(a[0]), affected: a };
    }
    const pref = w.prevTargets();
    const t = pref.sort((a, b) => dist(a, o) - dist(b, o))[0] || w.nearest(o);
    if (!t) return null;
    const hit = w.within(t, 90);
    hit.forEach(e => { e.air = 1.3; w.hurt(e, 6 * k); });
    w.part(t.x, t.y, '#e8f4ff', 100, 10);
    return { target: t, point: at(t), affected: hit };
  },

  freefall(w, inv, k, o) {
    if (inv) {
      const hit = w.within(o, 110, e => !(e.air > 0));
      hit.forEach(e => (e.air = 1));
      return { target: hit[0] || null, point: o, affected: hit };
    }
    const a = w.enemies.filter(e => w.live(e) && e.air > 0);
    if (!a.length) { w.pop(w.P.x, w.P.y - 26, 'nothing in the air', '#cfe'); return null; }
    a.forEach(e => { e.air = 0; w.hurt(e, 25 * k); w.ring(e.x, e.y, 60, 10 * k, '#e8e0ff'); });
    w.shake = 0.25;
    return { target: a[0], point: at(a[0]), affected: a };
  },

  milktooth(w, inv, k, o) {
    if (inv) {
      for (let a = 0; a < 4; a++) w.orbs.push({ kind: 'tooth', a: a * 1.57, t: 4, dmg: 5 * k, rad: 34, hp: 1, x: w.P.x, y: w.P.y });
      return null;
    }
    const p = w.prevCast && w.prevCast.point ? w.prevCast.point : (w.nearest(o) || o);
    for (let a = 0; a < 5; a++) {
      const ang = w.rnd(0, 6.28), r = w.rnd(10, 55);
      w.haz.push({ type: 'tooth', x: w.clampX(p.x + Math.cos(ang) * r), y: w.clampY(p.y + Math.sin(ang) * r), t: 5, dmg: 9 * k, r: 6 });
    }
    return { target: null, point: at(p), affected: w.within(p, 55) };
  },

  spit(w, inv, k, o) {
    const P = w.P;
    if (inv) {
      for (let a = 0; a < 10; a++) {
        const ang = a * 0.628;
        w.proj.push({ kind: 'shard', x: P.x, y: P.y, vx: Math.cos(ang) * 300, vy: Math.sin(ang) * 300, t: 0.8, hit: new Set(), dmg: 6 * k, r: 4, col: '#f5f1e6', block: true });
      }
      return null;
    }
    let tg = w.prevTargets();
    if (!tg.length) { const t = w.nearest(o); if (t) tg = [t]; }
    if (!tg.length) return null;
    for (let a = 0; a < 6; a++) {
      const t = tg[a % tg.length];
      w.shoot(o.x, o.y, t.x + w.rnd(-8, 8), t.y + w.rnd(-8, 8), { kind: 'shard', dmg: 6 * k, col: '#f5f1e6', sp: 380 });
    }
    return { target: tg[0], point: at(tg[0]), affected: tg };
  },

  wrongway(w, inv, k, o) {
    const P = w.P;
    if (inv) {
      const hit = w.within(P, 130);
      hit.forEach(e => {
        w.door(e.x, e.y);
        let x: number, y: number, g = 0;
        do { x = w.rnd(20, w.W - 20); y = w.rnd(20, w.FL - 20); g++; } while (Math.hypot(x - P.x, y - P.y) < 220 && g < 20);
        e.x = x; e.y = y; e.stun = 0.3;
        w.door(x, y);
      });
      return { target: hit[0] || null, point: o, affected: hit };
    }
    const a = w.prevTarget(o);
    if (!a) return null;
    const others = w.alive().filter(e => e !== a);
    const b = others.length ? others[w.rng.int(others.length)] : null;
    w.door(a.x, a.y);
    if (b) {
      w.door(b.x, b.y);
      const tx = a.x, ty = a.y;
      a.x = b.x; a.y = b.y; b.x = tx; b.y = ty;
      w.hurt(b, 8 * k);
      b.stun = 0.5;
    } else {
      a.x = w.rnd(20, w.W - 20); a.y = w.rnd(20, w.FL - 20);
      w.door(a.x, a.y);
    }
    w.hurt(a, 8 * k);
    a.stun = 0.5;
    return { target: a, point: at(a), affected: b ? [a, b] : [a] };
  },

  heavyfoot(w, inv, _k, _o) {
    const P = w.P;
    if (inv) {
      const e = w.nearest(P);
      let dx = P.fx, dy = P.fy;
      if (e) { dx = P.x - e.x; dy = P.y - e.y; }
      const m = Math.hypot(dx, dy) || 1;
      P.lurch = 0.25; P.lx = dx / m; P.ly = dy / m;
      P.inv = Math.max(P.inv, 0.25);
      return null;
    }
    const hit = w.within(P, 170);
    hit.forEach(e => (e.heavy = 1));
    w.rings.push({ x: P.x, y: P.y, r: 170, t: 0.35, col: '#8a80b8' });
    return { target: hit[0] || null, point: at(P), affected: hit };
  },

  pursuit(w, inv, k, o) {
    const P = w.P;
    if (inv) { w.allies.push({ type: 'decoy', x: P.x, y: P.y, t: 2.5 }); w.pop(P.x, P.y - 26, 'decoy!', '#cfd8ff'); return null; }
    const t = w.prevTarget(o);
    w.allies.push({ type: 'shadow', x: o.x, y: o.y, t: 3, target: t, dmg: 10 * k });
    return { target: t, point: t ? at(t) : o, affected: t ? [t] : [] };
  },

  footfall(w, inv, k, _o) {
    const P = w.P;
    const tr = w.lastTrail || [];
    const moved = tr.length > 1 && Math.hypot(tr[tr.length - 1].x - tr[0].x, tr[tr.length - 1].y - tr[0].y) > 20;
    if (inv) {
      if (moved) { P.shield = 1; w.pop(P.x, P.y - 26, 'shield', '#bfe9ff'); }
      else w.pop(P.x, P.y - 26, 'stood still: no shield', '#9fb6ff');
      return null;
    }
    const pts = moved ? w.samplePts(tr, 5) : [at(P)];
    pts.forEach((p, j) => w.haz.push({ type: 'foot', x: p.x, y: p.y, t: 0.35 + j * 0.06, dmg: 12 * k, r: 40 }));
    return { target: null, point: pts[pts.length - 1], affected: [] };
  },
};

// ================= PAYOFFS =================
export const PAYOFFS: Record<CardId, PayoffFn> = {
  avalanche(w, inv, k, ev) {
    const P = w.P;
    const c = 1 + (inv ? ev.castsAfter : ev.castsBefore);
    for (let a = 0; a < c; a++) {
      const al = w.alive();
      const t = al[w.rng.int(Math.max(1, al.length))];
      const ang = t ? Math.atan2(t.y - P.y, t.x - P.x) + w.rnd(-0.25, 0.25) : w.rnd(0, 6.28);
      w.proj.push({ kind: 'boulder', x: P.x, y: P.y, vx: Math.cos(ang) * 300, vy: Math.sin(ang) * 300, t: 1.6, hit: new Set(), dmg: 12 * k, r: 9, col: '#b8a58a', pierce: true });
    }
    w.pop(P.x, P.y - 30, 'Avalanche ×' + c, '#ff86b0');
    w.shake = 0.12;
  },

  first_light(w, inv, k, ev) {
    const P = w.P, n = ev.loopLength, i = ev.slot;
    if (inv) {
      const d = (i === n - 1 ? 3 : 1) * k;
      P.hidden = Math.max(P.hidden, d);
      w.pop(P.x, P.y - 30, 'Darkness ' + d.toFixed(1) + 's', '#8a80b8');
      return;
    }
    const d = i === 0 ? 5 : 2;
    w.within(P, 240).forEach(e => { e.exp = d; w.hurt(e, 5 * k, true); });
    w.flash = 0.25;
    w.pop(P.x, P.y - 30, 'First Light ' + d + 's', '#fff6c2');
  },

  hallways(w, inv, k, ev) {
    const P = w.P;
    const hops = 1 + (inv ? ev.castsAfter : ev.castsBefore);
    let from: Pt = at(P);
    const hit = new Set<ReturnType<World['spawn']>>();
    w.door(P.x, P.y);
    for (let h = 0; h < hops; h++) {
      const t = w.nearest(from, e => !hit.has(e));
      if (!t) break;
      hit.add(t);
      w.lines.push({ x1: from.x, y1: from.y, x2: t.x, y2: t.y, t: 0.4, col: '#cfd8ff' });
      w.door(t.x, t.y);
      w.hurt(t, 10 * k);
      from = at(t);
    }
    w.pop(P.x, P.y - 30, 'Hallways ×' + hops, '#ff86b0');
  },

  catchup(w, inv, k, ev) {
    const P = w.P, n = ev.loopLength, i = ev.slot;
    const f = n > 1 ? (inv ? (n - 1 - i) / (n - 1) : i / (n - 1)) : 1;
    P.dcd = Math.max(0, P.dcd - 1.5 * f * k);
    w.pop(P.x, P.y - 30, 'Dash ' + Math.round(f * 100) + '%', '#ff86b0');
  },
};

// ================= DREAMFORMS =================
export const FORMS: Record<FormId, FormFn> = {
  ice_rink(w, o) {
    w.zones.push({ type: 'ice', x: o.x, y: o.y, r: 125, t: 3, max: 3 });
    const hit = w.ring(o.x, o.y, 125, 10, '#dff6ff');
    return { target: hit[0] || null, point: o, affected: hit };
  },

  moth_lantern(w, _o) {
    for (let a = 0; a < 6; a++) w.orbs.push({ kind: 'moth', a: a * 1.05, t: 4, dmg: 9, rad: 46, hp: 3, lit: true, x: w.P.x, y: w.P.y });
    return null;
  },

  encore(w, o) {
    const t = w.nearest(o);
    if (!t) return null;
    w.pianos.push({ x: t.x - 20, y: t.y, t: 0.35, max: 0.35, dmg: 30, r: 55 });
    w.pianos.push({ x: t.x + 20, y: t.y, t: 0.5, max: 0.5, dmg: 30, r: 55 });
    return { target: t, point: at(t), affected: w.within(t, 55) };
  },

  grand_finale(w, o) {
    const t = w.nearest(o);
    if (!t) return null;
    const hit = w.within(t, 110);
    hit.forEach(e => (e.air = 1.4));
    w.pianos.push({ x: t.x, y: t.y, t: 0.45, max: 0.45, dmg: 35, r: 110 });
    return { target: t, point: at(t), affected: hit };
  },

  skyfall(w, o) {
    const t = w.nearest(o);
    if (!t) return null;
    const hit = w.within(t, 140);
    hit.forEach(e => (e.air = 0.6));
    w.queue.push({
      t: 0.5,
      f: () => {
        hit.forEach(e => { if (!w.live(e)) return; e.air = 0; w.hurt(e, 30); w.ring(e.x, e.y, 70, 15, '#e8e0ff'); });
        w.shake = 0.3;
      },
    });
    return { target: t, point: at(t), affected: hit };
  },

  ivory_hail(w, o) {
    const p = w.prevCast && w.prevCast.point ? w.prevCast.point : (w.nearest(o) || o);
    for (let a = 0; a < 5; a++) {
      const x = p.x + w.rnd(-40, 40), y = p.y + w.rnd(-40, 40);
      for (let b = 0; b < 4; b++) {
        const ang = w.rnd(0, 6.28);
        w.proj.push({ kind: 'shard', x, y, vx: Math.cos(ang) * 320, vy: Math.sin(ang) * 320, t: 0.7, hit: new Set(), dmg: 9, r: 4, col: '#dff6ff', pierce: true, chill: 1.5 });
      }
    }
    return { target: null, point: at(p), affected: w.within(p, 80) };
  },

  tooth_fairy(w, _o) {
    w.allies.push({ type: 'fairy', x: w.P.x, y: w.P.y - 30, t: 4, cd: 0 });
    return null;
  },

  neverwhere(w, o) {
    const t = w.nearest(o);
    if (!t) return null;
    const hit = w.alive().sort((a, b) => dist(a, t) - dist(b, t)).slice(0, 3);
    hit.forEach(e => { w.door(e.x, e.y); e.ban = 2.5; e.banTo = { x: w.rnd(30, w.W - 30), y: w.rnd(30, w.FL - 30) }; });
    return { target: t, point: at(t), affected: [] };
  },

  labyrinth(w, o) {
    const t = w.nearest(o);
    if (!t) return null;
    const hit = w.within(t, 150).slice(0, 5);
    const ds = [0, 1, 2].map(() => ({ x: w.rnd(40, w.W - 40), y: w.rnd(40, w.FL - 40) }));
    hit.forEach(e => (e.stun = 1.7));
    ds.forEach((d, j) => w.queue.push({
      t: 0.5 * (j + 1),
      f: () => {
        w.door(d.x, d.y);
        hit.forEach(e => { if (!w.live(e)) return; e.x = w.clampX(d.x + w.rnd(-25, 25)); e.y = w.clampY(d.y + w.rnd(-25, 25)); w.hurt(e, 10); });
      },
    }));
    return { target: t, point: at(t), affected: hit };
  },

  sleepwalker(w, _o) {
    w.allies.push({ type: 'giant', x: w.P.x, y: w.P.y, t: 3 });
    return null;
  },

  undertow(w, _o) {
    const tr = w.lastTrail && w.lastTrail.length > 1 ? w.samplePts(w.lastTrail, 4) : [at(w.P)];
    tr.forEach(p => w.haz.push({ type: 'whirl', x: p.x, y: p.y, t: 3, r: 80, dmg: 3 }));
    return { target: null, point: tr[0], affected: [] };
  },

  thin_ice(w, _o) {
    const tr = w.lastTrail && w.lastTrail.length > 1 ? w.lastTrail : [at(w.P)];
    const hit = new Set<ReturnType<World['spawn']>>();
    tr.forEach(p => w.within(p, 26).forEach(e => hit.add(e)));
    hit.forEach(e => { w.hurt(e, 12, true); e.chill = 1.5; });
    w.haz.push({ type: 'crack', x: tr[0].x, y: tr[0].y, pts: tr.slice(), t: 2, dmg: 0, r: 0 });
    return { target: null, point: tr[tr.length - 1], affected: [...hit] };
  },
};
