// The dream arena, ported from reference/feel-test-v2.html.
// Pure TypeScript (no Phaser): the Phaser scene reads this state and draws it.
// Units are CSS pixels and seconds, the same as the reference, so the feel matches.

import { cardDb, LoopEngine, type CardEvent, type CardId, type LoopEvent } from '../loop';
import { CASTS, FORMS, PAYOFFS } from './effects';
import { Rng } from './rng';
import type {
  Ally, CastResult, Door, EProj, Enemy, EnemyType, Hazard, Line, MoveInput, Orb, Particle,
  Piano, Player, Pop, Proj, Pt, Ring, Zone,
} from './types';

export const TUNING = {
  moveSpeed: 175,
  dashSpeed: 620,
  dashTime: 0.18,
  dashCooldown: 1.5,
  lurchSpeed: 520,
  slowScale: 0.1,
  lucidityDrain: 35,
  lucidityRegen: 4,
  lucidityStart: 60,
  lucidityPerKill: 3,
  hearts: 5,
  floorBar: 78,
  maxSlots: 6,
};

export const START_LOOP: CardId[] = ['rain', 'frost', 'moth_swarm', 'avalanche'];
export const START_POCKET: CardId[] = ['lamp', 'updraft', 'falling_piano'];

const TYPES: Record<EnemyType, { hp: number; sp: number; r: number; col: string }> = {
  wisp: { hp: 18, sp: 72, r: 12, col: '#9ff0ff' },
  charger: { hp: 26, sp: 55, r: 13, col: '#ff8a8a' },
  shusher: { hp: 30, sp: 48, r: 13, col: '#c9a3ff' },
  snorer: { hp: 14, sp: 34, r: 12, col: '#ffe08a' },
  starer: { hp: 22, sp: 50, r: 13, col: '#ffb36b' },
};

export type Phase = 'title' | 'play' | 'reward' | 'over';

export type ShotOpts = Partial<Omit<Proj, 'kind' | 'dmg'>> & { kind: Proj['kind']; dmg: number; sp?: number };

export const dist = (a: Pt, b: Pt) => Math.hypot(a.x - b.x, a.y - b.y);

export class World {
  W = 760;
  H = 360;
  readonly db = cardDb;
  rng: Rng;

  loop!: LoopEngine;
  P!: Player;
  enemies: Enemy[] = [];
  proj: Proj[] = [];
  eproj: EProj[] = [];
  orbs: Orb[] = [];
  haz: Hazard[] = [];
  zones: Zone[] = [];
  pianos: Piano[] = [];
  rings: Ring[] = [];
  parts: Particle[] = [];
  pops: Pop[] = [];
  doors: Door[] = [];
  lines: Line[] = [];
  allies: Ally[] = [];
  queue: Array<{ t: number; f: () => void }> = [];
  spawnQ: Array<{ t: number; type: EnemyType }> = [];
  trail: Pt[] = [];
  lastTrail: Pt[] = [];

  prevCast: CastResult | null = null;
  origin: Pt | null = null;
  originT = false;
  refl: Pt | null = null;

  luc = TUNING.lucidityStart;
  slow = false;
  wave = 0;
  between = -1;
  phase: Phase = 'title';
  forms: Record<string, true> = {};
  shake = 0;
  flash = 0;
  time = 0;
  reward: { options: CardId[]; slot: boolean } | null = null;

  constructor(seed?: number) {
    this.rng = new Rng(seed);
    this.reset();
  }

  get FL(): number {
    return this.H - TUNING.floorBar;
  }

  get formCount(): number {
    return this.db.forms.length;
  }

  resize(w: number, h: number): void {
    this.W = w;
    this.H = h;
    if (this.P) {
      this.P.x = this.clampX(this.P.x);
      this.P.y = this.clampY(this.P.y);
    }
  }

  reset(): void {
    this.P = {
      x: this.W / 2, y: this.FL * 0.55, r: 12, hp: TUNING.hearts, inv: 0, dt: 0, dcd: 0,
      fx: 1, fy: 0, hidden: 0, shield: 0, lurch: 0, lx: 0, ly: 0,
    };
    this.loop = new LoopEngine(this.db, START_LOOP, START_POCKET);
    this.enemies = []; this.proj = []; this.eproj = []; this.orbs = []; this.haz = [];
    this.zones = []; this.pianos = []; this.rings = []; this.parts = []; this.pops = [];
    this.doors = []; this.lines = []; this.allies = []; this.queue = []; this.spawnQ = [];
    this.trail = []; this.lastTrail = [];
    this.prevCast = null; this.origin = null; this.originT = false; this.refl = null;
    this.luc = TUNING.lucidityStart; this.slow = false; this.wave = 0; this.between = -1;
    this.forms = {}; this.shake = 0; this.flash = 0; this.time = 0; this.reward = null;
  }

  /** Start a fresh run. */
  start(): void {
    this.reset();
    this.phase = 'play';
    this.startWave();
  }

  // ---------------- helpers ----------------
  rnd = (a: number, b: number) => this.rng.range(a, b);
  clampX = (x: number) => Math.max(14, Math.min(this.W - 14, x));
  clampY = (y: number) => Math.max(14, Math.min(this.FL - 14, y));
  live = (e: Enemy) => !e.dead && !(e.ban > 0);
  alive = () => this.enemies.filter(this.live);
  immob = (e: Enemy) => e.fr > 0 || e.air > 0 || e.pin > 0 || e.stun > 0;

  part(x: number, y: number, col: string, sp = 80, n = 1): void {
    for (let k = 0; k < n; k++) {
      const a = this.rnd(0, 6.28), s = this.rnd(0.3, 1) * sp;
      this.parts.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, t: this.rnd(0.3, 0.7), col });
    }
  }

  pop(x: number, y: number, text: string, col = '#efe9ff', big = false): void {
    this.pops.push({ x, y, text, col, big, t: big ? 1.7 : 0.9 });
  }

  nearest(from: Pt = this.P, filter?: (e: Enemy) => boolean): Enemy | null {
    let b: Enemy | null = null, bd = 1e9;
    for (const e of this.enemies) {
      if (!this.live(e) || (filter && !filter(e))) continue;
      const d = dist(from, e);
      if (d < bd) { bd = d; b = e; }
    }
    return b;
  }

  within(pt: Pt, r: number, filter?: (e: Enemy) => boolean): Enemy[] {
    return this.enemies.filter(e => this.live(e) && Math.hypot(e.x - pt.x, e.y - pt.y) < r + e.r && (!filter || filter(e)));
  }

  hurt(e: Enemy, d: number, area = false): void {
    if (!this.live(e)) return;
    if (e.exp > 0) { d *= 1.5; e.exp = 0; }
    if (area && e.wet > 0) { d *= 1.5; e.wet = 0; }
    e.hp -= d;
    e.flash = 0.1;
    this.pop(e.x + this.rnd(-6, 6), e.y - e.r - 6 - (e.air > 0 ? 14 : 0), String(Math.round(d)), '#fff');
    if (e.hp <= 0) this.kill(e);
  }

  kill(e: Enemy): void {
    if (e.dead) return;
    e.dead = true;
    this.luc = Math.min(100, this.luc + TUNING.lucidityPerKill);
    this.part(e.x, e.y, e.col, 120, 10);
    if (e.type === 'snorer') this.explode(e);
  }

  explode(e: Enemy): void {
    this.ring(e.x, e.y, 85, 25, '#ffe08a');
    if (dist(e, this.P) < 85 + this.P.r) this.hitPlayer();
    this.shake = 0.25;
  }

  ring(x: number, y: number, r: number, dmg: number, col: string): Enemy[] {
    this.rings.push({ x, y, r, t: 0.35, col });
    const hit = this.within({ x, y }, r);
    hit.forEach(e => this.hurt(e, dmg, true));
    return hit;
  }

  hitPlayer(): void {
    const P = this.P;
    if (P.inv > 0 || P.dt > 0) return;
    if (P.shield > 0) { P.shield = 0; P.inv = 0.4; this.pop(P.x, P.y - 24, 'shield!', '#bfe9ff'); return; }
    P.hp--;
    P.inv = 0.9;
    this.shake = 0.3;
    this.part(P.x, P.y, '#ff86b0', 140, 12);
    if (P.hp <= 0) this.gameOver();
  }

  door(x: number, y: number): void {
    this.doors.push({ x, y, t: 0.6 });
  }

  prevTargets(): Enemy[] {
    const p = this.prevCast;
    return p && p.affected ? p.affected.filter(this.live) : [];
  }

  /** The previous Cast's target. Falls back to the nearest enemy when it's gone. */
  prevTarget(o: Pt): Enemy | null {
    const p = this.prevCast;
    if (p && p.target && this.live(p.target)) return p.target;
    const a = this.prevTargets();
    return a[0] || this.nearest(o);
  }

  shoot(x: number, y: number, tx: number, ty: number, o: ShotOpts): void {
    const { sp = 360, ...rest } = o;
    const d = Math.hypot(tx - x, ty - y) || 1;
    this.proj.push({ x, y, vx: (tx - x) / d * sp, vy: (ty - y) / d * sp, t: 1.6, hit: new Set(), r: 5, col: '#fff', ...rest });
  }

  samplePts(tr: Pt[], n: number): Pt[] {
    if (tr.length <= n) return tr.slice();
    const out: Pt[] = [];
    for (let j = 0; j < n; j++) out.push(tr[Math.floor(j * (tr.length - 1) / (n - 1))]);
    return out;
  }

  // ---------------- player ----------------
  dash(): void {
    const P = this.P;
    if (this.phase !== 'play' || P.dcd > 0) return;
    P.dt = TUNING.dashTime;
    P.dcd = TUNING.dashCooldown;
    P.inv = Math.max(P.inv, 0.25);
    this.part(P.x, P.y, '#ffffff', 60, 8);
  }

  /** Hold-and-drag started: slow time if there's Lucidity to spend. */
  beginSlow(): void {
    if (this.luc > 1) this.slow = true;
  }

  endSlow(): void {
    this.slow = false;
  }

  // ---------------- the Loop ----------------
  handle(ev: LoopEvent): void {
    const P = this.P;
    switch (ev.type) {
      case 'pulse':
        this.enemies.forEach(e => (e.heavy = 0)); // Heavyfoot lasts until the next card fires
        this.lastTrail = this.trail; // Footfall path since the previous firing
        this.trail = [{ x: P.x, y: P.y }];
        break;
      case 'cycle':
        break;
      case 'card':
        if (ev.delay > 0) this.queue.push({ t: ev.delay, f: () => this.doCard(ev) });
        else this.doCard(ev);
        break;
      case 'prime':
        this.pop(P.x, P.y - 26, this.db.card(ev.card).name + ' primes…', '#ffd166');
        break;
      case 'shaper':
        this.pop(P.x, P.y - 26, this.db.card(ev.card).name + '…', '#ffd166');
        break;
      case 'silenced':
        this.pop(P.x, P.y - 28, this.db.card(ev.card).name + ' silenced', '#c9a3ff');
        break;
      case 'dud':
        if (ev.refund > 0) {
          this.luc = Math.min(100, this.luc + ev.refund);
          this.pop(P.x, P.y - 14, `+${ev.refund} Lucidity`, '#b59cff');
        }
        this.pop(P.x, P.y - 32, 'dud: ' + ev.reason.replace(/\.$/, ''), '#c9a3ff');
        this.part(P.x, P.y, '#8a80b8', 50, 8);
        break;
      case 'dreamform': {
        const isNew = !this.forms[ev.form];
        this.forms[ev.form] = true;
        this.pop(this.W / 2, this.FL * 0.3, (isNew ? 'New Dreamform: ' : '') + ev.name, '#ffd166', true);
        const o = this.takeOrigin(null);
        const fn = FORMS[ev.form];
        if (!fn) throw new Error(`No Dreamform behavior registered for ${ev.form}`);
        const res = fn(this, o);
        if (res) this.prevCast = res;
        break;
      }
    }
  }

  takeOrigin(id: CardId | null): Pt {
    const P = this.P;
    if (id === 'mirror_step') return { x: P.x, y: P.y };
    if (this.origin) { const o = this.origin; this.origin = null; this.refl = null; return o; }
    if (this.originT) {
      this.originT = false;
      const t = this.nearest(P);
      if (t) { this.door(t.x, t.y); return { x: t.x, y: t.y }; }
    }
    return { x: P.x, y: P.y };
  }

  doCard(ev: CardEvent): void {
    const { card: id, inverted: inv, strength: k } = ev;
    if (ev.kind === 'cast') {
      const fn = CASTS[id];
      if (!fn) throw new Error(`No Cast behavior registered for ${id}`);
      const o = this.takeOrigin(id);
      const res = fn(this, inv, k, o);
      if (res) this.prevCast = res;
      if (inv && !ev.echo) this.pop(this.P.x, this.P.y - 40, 'Inverted ' + this.db.card(id).name, '#ffd166');
    } else {
      const fn = PAYOFFS[id];
      if (!fn) throw new Error(`No Payoff behavior registered for ${id}`);
      fn(this, inv, k, ev);
    }
  }

  // ---------------- waves ----------------
  startWave(): void {
    this.wave++;
    const n = this.wave, list: EnemyType[] = [];
    const cnt = 4 + n * 2;
    for (let k = 0; k < cnt; k++) {
      let t: EnemyType = 'wisp';
      const r = this.rng.next();
      if (n === 2) t = k < 2 ? 'charger' : k < 3 ? 'starer' : 'wisp';
      else if (n >= 3) t = r < 0.3 ? 'wisp' : r < 0.5 ? 'charger' : r < 0.65 ? 'shusher' : r < 0.82 ? 'snorer' : 'starer';
      list.push(t);
    }
    this.spawnQ = list.map((type, k) => ({ t: k * 0.45, type }));
    this.between = -1;
  }

  spawn(type: EnemyType, at?: Pt): Enemy {
    const T = TYPES[type], side = this.rng.int(4);
    let x: number, y: number;
    if (side === 0) { x = this.rnd(0, this.W); y = -14; }
    else if (side === 1) { x = this.W + 14; y = this.rnd(0, this.FL); }
    else if (side === 2) { x = this.rnd(0, this.W); y = this.FL + 10; }
    else { x = -14; y = this.rnd(0, this.FL); }
    if (at) { x = at.x; y = at.y; }
    const hp = Math.round(T.hp * (1 + 0.12 * (Math.max(1, this.wave) - 1)));
    const e: Enemy = {
      type, x, y, r: T.r, sp: T.sp, col: T.col, hp, max: hp, flash: 0, st: 'chase', wt: 0, lx: 0, ly: 0, sh: 0,
      life: this.rnd(6, 9), wa: this.rnd(0, 6.28), cd: this.rnd(1.5, 2.5),
      wet: 0, exp: 0, air: 0, pin: 0, fr: 0, chill: 0, heavy: 0, stun: 0, slide: 0, svx: 0, svy: 0,
      ban: 0, banTo: null, oc: 0, wh: 0, dead: false,
    };
    this.enemies.push(e);
    return e;
  }

  showReward(): void {
    this.phase = 'reward';
    this.slow = false;
    const ids = this.db.cardIds, options: CardId[] = [];
    while (options.length < 3) {
      const c = this.rng.pick(ids);
      if (!options.includes(c)) options.push(c);
    }
    this.reward = { options, slot: this.wave % 2 === 0 && this.loop.slots.length < TUNING.maxSlots };
  }

  pickReward(id: CardId): void {
    if (!this.reward) return;
    if (this.reward.slot) this.loop.addSlot(id);
    else this.loop.addToPocket(id);
    this.reward = null;
    this.phase = 'play';
    this.startWave();
  }

  gameOver(): void {
    this.phase = 'over';
    this.slow = false;
  }

  // ---------------- update ----------------
  update(rdt: number, mv: MoveInput): void {
    if (this.phase !== 'play') return;
    const P = this.P;
    if (this.slow) {
      this.luc -= TUNING.lucidityDrain * rdt;
      if (this.luc <= 0) { this.luc = 0; this.slow = false; }
    } else this.luc = Math.min(100, this.luc + TUNING.lucidityRegen * rdt);
    const dt = rdt * (this.slow ? TUNING.slowScale : 1);
    this.time += dt;
    this.shake = Math.max(0, this.shake - rdt);
    this.flash = Math.max(0, this.flash - rdt);

    this.queue = this.queue.filter(q => { q.t -= dt; if (q.t <= 0) { q.f(); return false; } return true; });
    if (this.phase !== 'play') return;
    if (this.spawnQ.length) {
      this.spawnQ.forEach(s => (s.t -= dt));
      while (this.spawnQ.length && this.spawnQ[0].t <= 0) this.spawn(this.spawnQ.shift()!.type);
    }

    for (const ev of this.loop.tick(dt)) {
      this.handle(ev);
      if (this.phase !== 'play') return;
    }

    // player
    if (mv.m > 0.15) { P.fx = mv.x / (mv.m || 1); P.fy = mv.y / (mv.m || 1); }
    let sp = TUNING.moveSpeed, dx = mv.x, dy = mv.y;
    if (P.dt > 0) { sp = TUNING.dashSpeed; dx = P.fx; dy = P.fy; }
    else if (P.lurch > 0) { sp = TUNING.lurchSpeed; dx = P.lx; dy = P.ly; }
    P.x = this.clampX(P.x + dx * sp * dt);
    P.y = this.clampY(P.y + dy * sp * dt);
    if (P.dt > 0) { P.dt -= dt; this.part(P.x, P.y, '#ffffff55', 10); }
    P.lurch = Math.max(0, P.lurch - dt);
    P.dcd = Math.max(0, P.dcd - dt);
    P.inv = Math.max(0, P.inv - dt);
    P.hidden = Math.max(0, P.hidden - dt);
    const lt = this.trail[this.trail.length - 1];
    if (!lt || Math.hypot(lt.x - P.x, lt.y - P.y) > 8) this.trail.push({ x: P.x, y: P.y });
    this.zones = this.zones.filter(z => (z.t -= dt) > 0);

    this.updateEnemies(dt);
    if (this.phase !== 'play') return;
    this.updateProjectiles(dt);
    if (this.phase !== 'play') return;

    this.pianos = this.pianos.filter(p => {
      p.t -= dt;
      if (p.t <= 0) {
        this.within(p, p.r).forEach(e => this.hurt(e, p.dmg * (this.immob(e) ? 2 : 1), true));
        this.rings.push({ x: p.x, y: p.y, r: p.r, t: 0.35, col: '#e8e0ff' });
        this.shake = 0.2;
        this.part(p.x, p.y, '#e8e0ff', 160, 14);
        return false;
      }
      return true;
    });
    this.rings = this.rings.filter(r => (r.t -= dt) > 0);
    this.doors = this.doors.filter(r => (r.t -= dt) > 0);
    this.lines = this.lines.filter(r => (r.t -= dt) > 0);
    this.parts = this.parts.filter(p => { p.t -= dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vx *= 0.92; p.vy *= 0.92; return p.t > 0; });
    this.enemies = this.enemies.filter(e => !e.dead);
    if (!this.enemies.length && !this.spawnQ.length && this.between < 0) this.between = 1.1;
    if (this.between > 0) {
      this.between -= rdt;
      if (this.between <= 0) {
        this.between = -1;
        this.proj = []; this.eproj = []; this.haz = []; this.allies = [];
        this.showReward();
      }
    }
  }

  /** Pops float in real time, even while the game is paused on a menu. */
  updatePops(rdt: number): void {
    this.pops = this.pops.filter(p => { p.t -= rdt; p.y -= (p.big ? 8 : 28) * rdt; return p.t > 0; });
  }

  private updateEnemies(dt: number): void {
    const P = this.P;
    const decoy = this.allies.find(a => a.type === 'decoy');
    for (const e of this.enemies) {
      if (e.dead) continue;
      if (e.ban > 0) {
        e.ban -= dt;
        if (e.ban <= 0 && e.banTo) { e.x = e.banTo.x; e.y = e.banTo.y; this.door(e.x, e.y); this.hurt(e, 15); }
        continue;
      }
      e.flash = Math.max(0, e.flash - dt);
      for (const k of ['wet', 'exp', 'air', 'pin', 'fr', 'chill', 'stun', 'slide'] as const) if (e[k] > 0) e[k] = Math.max(0, e[k] - dt);
      let s = e.sp;
      if (e.chill > 0) s *= 0.5;
      if (e.heavy) s *= 0.3;
      if (this.immob(e)) { if (e.type === 'charger' && e.st !== 'chase') e.st = 'chase'; continue; }
      const inIce = this.zones.some(z => z.type === 'ice' && Math.hypot(e.x - z.x, e.y - z.y) < z.r);
      const tg: Pt | null = decoy ? decoy : (P.hidden > 0 ? null : P);
      const tx = tg ? tg.x : e.x + Math.cos(e.wa) * 50, ty = tg ? tg.y : e.y + Math.sin(e.wa) * 50;
      if (!tg) e.wa += this.rnd(-1, 1) * dt;
      const d = Math.hypot(tx - e.x, ty - e.y) || 1, ux = (tx - e.x) / d, uy = (ty - e.y) / d;
      if (inIce && e.slide <= 0) { e.slide = 1.2; e.svx = ux * Math.max(60, e.sp) * 1.6; e.svy = uy * Math.max(60, e.sp) * 1.6; }
      if (e.slide > 0) {
        e.x += e.svx * dt; e.y += e.svy * dt;
        if (e.x < 12 || e.x > this.W - 12) e.svx *= -1;
        if (e.y < 12 || e.y > this.FL - 12) e.svy *= -1;
        for (const o of this.enemies) if (o !== e && this.live(o) && dist(o, e) < o.r + e.r && (e.oc || 0) <= this.time) { this.hurt(o, 8); this.hurt(e, 8); e.oc = this.time + 0.5; }
      } else if (e.type === 'charger') {
        if (e.st === 'chase') { e.x += ux * s * dt; e.y += uy * s * dt; if (tg && d < 175) { e.st = 'wind'; e.wt = 0.7; e.lx = ux; e.ly = uy; } }
        else if (e.st === 'wind') { e.wt -= dt; if (e.wt <= 0) { e.st = 'dash'; e.wt = 0.35; } }
        else if (e.st === 'dash') { e.wt -= dt; e.x += e.lx * 430 * (s / e.sp) * dt; e.y += e.ly * 430 * (s / e.sp) * dt; if (e.wt <= 0) { e.st = 'rest'; e.wt = 0.8; } }
        else { e.wt -= dt; if (e.wt <= 0) e.st = 'chase'; }
      } else if (e.type === 'shusher') {
        if (d > 62) { e.x += ux * s * dt; e.y += uy * s * dt; }
        if (tg === P && d < 80) {
          e.sh += dt;
          if (e.sh > 1 && !this.loop.silenced) { this.loop.silenceNext(); e.sh = -2; this.pop(e.x, e.y - 20, 'shh!', '#c9a3ff'); }
        } else e.sh = Math.max(0, e.sh - dt);
      } else if (e.type === 'snorer') {
        e.wa += this.rnd(-1.5, 1.5) * dt;
        e.x += Math.cos(e.wa) * s * dt; e.y += Math.sin(e.wa) * s * dt;
        e.life -= dt;
        if (dist(e, P) < e.r + P.r + 2 || e.life <= 0) { this.kill(e); if (this.phase !== 'play') return; continue; }
      } else if (e.type === 'starer') {
        if (d < 170) { e.x -= ux * s * dt; e.y -= uy * s * dt; } else if (d > 230) { e.x += ux * s * dt; e.y += uy * s * dt; }
        e.cd -= dt;
        if (e.cd <= 0) { e.cd = 2.4; if (tg) this.eproj.push({ x: e.x, y: e.y, vx: ux * 150, vy: uy * 150, t: 4 }); }
      } else { e.x += ux * s * dt; e.y += uy * s * dt; }
      const dp = dist(e, P);
      if (e.type !== 'snorer' && dp < e.r + P.r) {
        this.hitPlayer();
        if (this.phase !== 'play') return;
        const m = dp || 1;
        e.x -= (P.x - e.x) / m * 18; e.y -= (P.y - e.y) / m * 18;
      }
      e.x = Math.max(-20, Math.min(this.W + 20, e.x));
      e.y = Math.max(-20, Math.min(this.FL + 10, e.y));
    }
    // separation
    const es = this.enemies;
    for (let a = 0; a < es.length; a++) for (let b = a + 1; b < es.length; b++) {
      const A = es[a], B = es[b];
      if (!this.live(A) || !this.live(B)) continue;
      const d = dist(A, B), m = A.r + B.r;
      if (d > 0 && d < m) {
        const k = (m - d) / d / 2;
        A.x -= (B.x - A.x) * k; A.y -= (B.y - A.y) * k;
        B.x += (B.x - A.x) * k; B.y += (B.y - A.y) * k;
      }
    }
  }

  private updateProjectiles(dt: number): void {
    const P = this.P;
    // player projectiles
    for (const p of this.proj) {
      p.t -= dt;
      if (p.home !== undefined) {
        let t = p.home;
        if (!t || !this.live(t)) { t = this.nearest(p, e => e.exp > 0) || this.nearest(p); p.home = t || null; }
        if (t) {
          const d = Math.hypot(t.x - p.x, t.y - p.y) || 1;
          p.vx += ((t.x - p.x) / d * 300 - p.vx) * Math.min(1, 5 * dt);
          p.vy += ((t.y - p.y) / d * 300 - p.vy) * Math.min(1, 5 * dt);
        }
      }
      p.x += p.vx * dt; p.y += p.vy * dt;
      for (const e of this.enemies) {
        if (!this.live(e) || p.hit.has(e)) continue;
        if (Math.hypot(e.x - p.x, e.y - p.y) < e.r + p.r) {
          this.hurt(e, p.dmg);
          if (p.chill) e.chill = p.chill;
          p.hit.add(e);
          if (!p.pierce) { p.t = 0; break; }
        }
      }
      if (p.block) for (const q of this.eproj) if (Math.hypot(q.x - p.x, q.y - p.y) < 10) { q.t = 0; p.t = 0; }
    }
    this.proj = this.proj.filter(p => p.t > 0 && p.x > -40 && p.x < this.W + 40 && p.y > -40 && p.y < this.H + 40);
    // orbiting guards
    for (const o of this.orbs) {
      o.t -= dt;
      o.a += (o.kind === 'moth' ? 4 : 3) * dt;
      o.x = P.x + Math.cos(o.a) * o.rad; o.y = P.y + Math.sin(o.a) * o.rad;
      for (const e of this.enemies) if (this.live(e) && dist(e, o) < e.r + 6 && (e.oc || 0) <= this.time) { this.hurt(e, o.dmg); e.oc = this.time + 0.4; }
      for (const q of this.eproj) if (q.t > 0 && Math.hypot(q.x - o.x, q.y - o.y) < 11) { q.t = 0; o.hp--; if (o.hp <= 0) o.t = 0; this.part(o.x, o.y, '#fff', 60, 4); }
    }
    this.orbs = this.orbs.filter(o => o.t > 0);
    // enemy projectiles
    for (const q of this.eproj) {
      q.t -= dt; q.x += q.vx * dt; q.y += q.vy * dt;
      if (Math.hypot(q.x - P.x, q.y - P.y) < P.r + 6) { q.t = 0; this.hitPlayer(); if (this.phase !== 'play') return; }
    }
    this.eproj = this.eproj.filter(q => q.t > 0 && q.x > -30 && q.x < this.W + 30 && q.y > -30 && q.y < this.FL + 30);
    // hazards
    for (const h of this.haz) {
      h.t -= dt;
      if (h.type === 'tooth') {
        for (const e of this.enemies) if (this.live(e) && !(e.air > 0) && Math.hypot(e.x - h.x, e.y - h.y) < e.r + 6) { this.hurt(e, h.dmg); h.t = 0; break; }
      } else if (h.type === 'foot' && h.t <= 0) this.ring(h.x, h.y, 40, h.dmg, '#ffb36b');
      else if (h.type === 'whirl') {
        for (const e of this.enemies) {
          if (!this.live(e)) continue;
          const d = Math.hypot(e.x - h.x, e.y - h.y);
          if (d < h.r && d > 4) {
            e.x += (h.x - e.x) / d * 90 * dt; e.y += (h.y - e.y) / d * 90 * dt;
            e.wh += 6 * dt;
            if (e.wh >= 3) { this.hurt(e, 3); e.wh = 0; }
          }
        }
      }
    }
    this.haz = this.haz.filter(h => h.t > 0);
    // allies
    for (const a of this.allies) {
      a.t -= dt;
      if (a.type === 'shadow') {
        if (!a.target || !this.live(a.target)) a.target = this.nearest(a);
        const t = a.target;
        if (t) {
          const d = dist(a, t) || 1;
          a.x += (t.x - a.x) / d * 210 * dt; a.y += (t.y - a.y) / d * 210 * dt;
          if (d < t.r + 10 && (t.oc || 0) <= this.time) { this.hurt(t, a.dmg ?? 10); t.oc = this.time + 0.45; }
        }
      } else if (a.type === 'giant') {
        const t = this.nearest(a);
        if (t) { const d = dist(a, t) || 1; a.x += (t.x - a.x) / d * 120 * dt; a.y += (t.y - a.y) / d * 120 * dt; }
        for (const e of this.enemies) if (this.live(e) && dist(e, a) < e.r + 28 && (e.oc || 0) <= this.time) { this.hurt(e, 15); e.chill = 1; e.oc = this.time + 0.6; }
      } else if (a.type === 'decoy') {
        const t = this.nearest(a);
        if (t) { const d = dist(a, t) || 1; a.x = this.clampX(a.x - (t.x - a.x) / d * 120 * dt); a.y = this.clampY(a.y - (t.y - a.y) / d * 120 * dt); }
      } else if (a.type === 'fairy') {
        a.x += (P.x + 20 - a.x) * Math.min(1, 4 * dt);
        a.y += (P.y - 34 - a.y) * Math.min(1, 4 * dt);
        a.cd = (a.cd ?? 0) - dt;
        if (a.cd <= 0) {
          const t = this.nearest(a, e => e.exp > 0) || this.nearest(a);
          if (t) { a.cd = 0.35; t.exp = Math.max(t.exp, 1); this.shoot(a.x, a.y, t.x, t.y, { kind: 'shard', dmg: 10, col: '#fff6c2', sp: 420 }); }
        }
      }
    }
    this.allies = this.allies.filter(a => a.t > 0);
  }
}
