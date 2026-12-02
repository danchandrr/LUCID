// The Loop engine: decides WHAT fires and WHEN, from the card order alone.
// It knows nothing about the world (enemies, positions, damage). The game reads
// the events it returns and runs each card's behavior from a registry keyed by card id.
// Pure TypeScript: no Phaser imports.

import type { CardDb } from './data';
import type { CardId, CardInstance, CardKind, FormId, Zone } from './types';

export interface LoopTuning {
  /** Seconds between slots. */
  pulse: number;
  /** Strength multiplier of an Echo repeat. */
  echoStrength: number;
  /** Seconds after the original before the Echo repeat lands. */
  echoDelay: number;
  /** Lucidity refunded by a dud (at most once per Loop). */
  dudRefund: number;
  /** Pocket capacity. */
  pocketSize: number;
}

export const DEFAULT_TUNING: LoopTuning = {
  pulse: 0.6,
  echoStrength: 0.6,
  echoDelay: 0.22,
  dudRefund: 15,
  pocketSize: 3,
};

/** A slot fired. Comes first in every fire, before any effect. */
export interface PulseEvent { type: 'pulse'; slot: number }
/** Slot 0 is about to fire: a new Loop starts. Nothing carries over the boundary. */
export interface CycleEvent { type: 'cycle' }
/** A card's own effect should run (a Cast or a Payoff). */
export interface CardEvent {
  type: 'card';
  card: CardId;
  kind: CardKind;
  slot: number;
  inverted: boolean;
  /** 1 for the card itself, echoStrength for an Echo repeat. */
  strength: number;
  /** Seconds to wait before running the effect (Echo repeats are delayed). */
  delay: number;
  /** True for the Echo repeat. */
  echo: boolean;
  /** True when a primed card fired on its own because its pair was broken by a reorder. */
  broken: boolean;
  /** Casts that fired earlier this Loop (both cards of a Dreamform count). For Avalanche/Hallways. */
  castsBefore: number;
  /** Cast cards sitting after this slot. For inverted Avalanche/Hallways. */
  castsAfter: number;
  loopLength: number;
}
/** The first card of a reacting pair primes (gold glow) and waits for the next slot. */
export interface PrimeEvent { type: 'prime'; slot: number; card: CardId }
/** A Shaper readied itself for the next eligible card. */
export interface ShaperEvent { type: 'shaper'; slot: number; card: CardId }
/** A Shusher silenced this card. */
export interface SilencedEvent { type: 'silenced'; slot: number; card: CardId }
/** The pair fused. Replaces both cards' normal effects. */
export interface DreamformEvent {
  type: 'dreamform'; form: FormId; name: string;
  first: CardId; second: CardId; slot: number; primedSlot: number;
}
/** The pair misfired. Both cards are cancelled. refund is 0 if a dud already refunded this Loop. */
export interface DudEvent {
  type: 'dud'; first: CardId; second: CardId; slot: number; primedSlot: number;
  reason: string; refund: number;
}

export type LoopEvent =
  | PulseEvent | CycleEvent | CardEvent | PrimeEvent | ShaperEvent
  | SilencedEvent | DreamformEvent | DudEvent;

export interface Primed {
  slot: number;
  card: CardId;
  uid: number;
  /** An Echo was pending when this card primed; it carries over past the pair. */
  echo: boolean;
}

export class LoopEngine {
  readonly db: CardDb;
  readonly tuning: LoopTuning;
  slots: CardInstance[] = [];
  pocket: CardInstance[] = [];

  /** Slot that fires on the next pulse. */
  next = 0;
  /** Seconds since the last pulse. */
  timer = 0;
  /** Slot that fired most recently (for the UI highlight). */
  active = -1;

  primed: Primed | null = null;
  pendingEcho = false;
  pendingInvert = false;
  silenced = false;
  refunded = false;
  castsThisLoop = 0;

  private uidSeq = 0;

  constructor(db: CardDb, slots: CardId[], pocket: CardId[] = [], tuning: Partial<LoopTuning> = {}) {
    this.db = db;
    this.tuning = { ...DEFAULT_TUNING, ...tuning };
    this.slots = slots.map(id => this.make(id));
    this.pocket = pocket.map(id => this.make(id));
  }

  make(id: CardId): CardInstance {
    this.db.card(id); // throws on unknown ids
    return { id, uid: ++this.uidSeq };
  }

  /** Advance time. Returns every event from slots that fired during dt. */
  tick(dt: number): LoopEvent[] {
    const out: LoopEvent[] = [];
    if (!this.slots.length) return out;
    if (this.next >= this.slots.length) this.next = 0;
    this.timer += dt;
    while (this.timer >= this.tuning.pulse) {
      this.timer -= this.tuning.pulse;
      out.push(...this.fireNext());
    }
    return out;
  }

  /** Fire the next slot right now, ignoring the timer. */
  fireNext(): LoopEvent[] {
    if (!this.slots.length) return [];
    if (this.next >= this.slots.length) this.next = 0;
    const i = this.next;
    const out = this.fireAt(i);
    this.active = i;
    this.next = (i + 1) % this.slots.length;
    return out;
  }

  /** Fire one full Loop from the current position. */
  fireLoop(): LoopEvent[] {
    const out: LoopEvent[] = [];
    for (let k = 0; k < this.slots.length; k++) out.push(...this.fireNext());
    return out;
  }

  /** The Shusher's effect: the next card to fire is silenced. */
  silenceNext(): void {
    this.silenced = true;
  }

  castsAfter(i: number): number {
    let c = 0;
    for (let j = i + 1; j < this.slots.length; j++) if (this.db.kind(this.slots[j].id) === 'cast') c++;
    return c;
  }

  fireAt(i: number): LoopEvent[] {
    const out: LoopEvent[] = [];
    const n = this.slots.length;
    const c = this.slots[i];
    if (!c) return out;

    out.push({ type: 'pulse', slot: i });
    if (i === 0) {
      out.push({ type: 'cycle' });
      // Nothing crosses the Loop boundary. A card still primed from the last Loop fires alone.
      if (this.primed) {
        const pr = this.primed;
        this.primed = null;
        this.fireNormal(pr.card, false, pr.slot, pr.echo, true, out);
      }
      this.castsThisLoop = 0;
      this.refunded = false;
      this.pendingEcho = false;
      this.pendingInvert = false;
    }

    if (this.primed) {
      // The first card primed; this one releases the Dreamform or dud.
      const pr = this.primed;
      this.primed = null;
      const r = this.db.reaction(pr.card, c.id);
      const intact = pr.slot === i - 1 && this.slots[pr.slot]?.uid === pr.uid;
      if (r && r.type !== 'normal' && intact) {
        this.resolve(r.type === 'dud', pr, c.id, i, out);
        return out;
      }
      // A reorder broke the pair: the primed card fires on its own, then this card carries on.
      this.fireNormal(pr.card, false, pr.slot, pr.echo, true, out);
    }

    if (this.silenced) {
      this.silenced = false;
      out.push({ type: 'silenced', slot: i, card: c.id });
      return out;
    }

    const kind = this.db.kind(c.id);
    if (kind === 'shaper') {
      // Shapers wait for the next eligible card and skip over other shapers.
      if (c.id === 'echo') this.pendingEcho = true;
      else this.pendingInvert = true;
      out.push({ type: 'shaper', slot: i, card: c.id });
      return out;
    }

    const inv = this.pendingInvert;
    const echo = this.pendingEcho;
    this.pendingInvert = false;
    this.pendingEcho = false;

    const nx = this.slots[i + 1];
    // Inverted cards never react. The last slot never primes (no crossing the boundary).
    if (!inv && i < n - 1 && nx && this.db.primes(c.id, nx.id)) {
      this.primed = { slot: i, card: c.id, uid: c.uid, echo };
      out.push({ type: 'prime', slot: i, card: c.id });
      return out;
    }
    this.fireNormal(c.id, inv, i, echo, false, out);
    return out;
  }

  private fireNormal(card: CardId, inverted: boolean, slot: number, echo: boolean, broken: boolean, out: LoopEvent[]): void {
    const kind = this.db.kind(card);
    const castsBefore = this.castsThisLoop;
    if (kind === 'cast') this.castsThisLoop++;
    const base: CardEvent = {
      type: 'card', card, kind, slot, inverted, strength: 1, delay: 0, echo: false, broken,
      castsBefore, castsAfter: this.castsAfter(slot), loopLength: this.slots.length,
    };
    out.push(base);
    // Echo repeats the card at reduced strength. It never repeats Shapers or Dreamforms.
    if (echo) out.push({ ...base, strength: this.tuning.echoStrength, delay: this.tuning.echoDelay, echo: true });
  }

  private resolve(isDud: boolean, pr: Primed, second: CardId, slot: number, out: LoopEvent[]): void {
    const r = this.db.reaction(pr.card, second)!;
    if (isDud) {
      const refund = this.refunded ? 0 : this.tuning.dudRefund;
      this.refunded = true;
      out.push({ type: 'dud', first: pr.card, second, slot, primedSlot: pr.slot, reason: r.dreamLogic, refund });
    } else {
      // Both cards of a fused pair count as Casts for Avalanche and Hallways.
      this.castsThisLoop += (this.db.kind(pr.card) === 'cast' ? 1 : 0) + (this.db.kind(second) === 'cast' ? 1 : 0);
      out.push({ type: 'dreamform', form: r.formId!, name: r.name!, first: pr.card, second, slot, primedSlot: pr.slot });
    }
    // An Echo waiting before the pair carries over to the next card after it.
    this.pendingEcho = pr.echo;
  }

  // ---------------- Reordering ----------------
  // Reordering never resets the firing timer or re-fires spent slots: next/timer are untouched.

  list(zone: Zone): CardInstance[] {
    return zone === 'loop' ? this.slots : this.pocket;
  }

  /**
   * Swap a card with another card or an empty Pocket space.
   * Returns false when nothing changed. Loop slots can't be left empty.
   */
  swap(a: Zone, i: number, b: Zone, j: number): boolean {
    if (a === b && i === j) return false;
    const A = this.list(a), B = this.list(b);
    const src = A[i], dst = B[j];
    if (!src) return false;
    if (!dst) {
      if (a === 'loop') return false;
      A.splice(i, 1);
      B.push(src);
      return true;
    }
    A[i] = dst;
    B[j] = src;
    return true;
  }

  addSlot(id: CardId): void {
    this.slots.push(this.make(id));
  }

  /** Add to the Pocket. When it's full, the top (oldest) card is replaced. */
  addToPocket(id: CardId): void {
    if (this.pocket.length >= this.tuning.pocketSize) this.pocket.shift();
    this.pocket.push(this.make(id));
  }
}
