import { describe, expect, it } from 'vitest';
import { cardDb } from './data';
import { LoopEngine, type LoopEvent } from './engine';
import type { CardId } from './types';

// Catchup has no reactions with anything, so it is a neutral filler card.
const FILL = 'catchup';

const engine = (slots: CardId[], pocket: CardId[] = []) => new LoopEngine(cardDb, slots, pocket);
const of = <T extends LoopEvent['type']>(evs: LoopEvent[], type: T) =>
  evs.filter((e): e is Extract<LoopEvent, { type: T }> => e.type === type);
const cards = (evs: LoopEvent[]) => of(evs, 'card');
const fired = (evs: LoopEvent[], id: CardId) => cards(evs).filter(e => e.card === id);

const pairLabel = (r: { first: string; then: string; name: string | null }) =>
  `${r.first} > ${r.then}${r.name ? ` (${r.name})` : ''}`;

describe('card data (design/cards.json)', () => {
  it('has 20 cards, 12 Dreamforms, 10 duds, 2 normal reverse orders and 14 combat rules', () => {
    expect(cardDb.cards.size).toBe(20);
    expect(cardDb.forms).toHaveLength(12);
    expect(cardDb.duds).toHaveLength(10);
    expect(cardDb.normals).toHaveLength(2);
    expect(cardDb.rules).toHaveLength(14);
  });

  it('gives every Dreamform a unique id', () => {
    const ids = cardDb.forms.map(f => f.formId);
    expect(new Set(ids).size).toBe(12);
    expect(ids.every(Boolean)).toBe(true);
  });

  it('only Echo and Invert are Shapers', () => {
    const shapers = cardDb.cardIds.filter(id => cardDb.kind(id) === 'shaper').sort();
    expect(shapers).toEqual(['echo', 'invert']);
  });
});

describe('every card fires, normal and inverted', () => {
  const nonShapers = cardDb.cardIds.filter(id => cardDb.kind(id) !== 'shaper');

  it.each(nonShapers)('%s fires normally', id => {
    const e = engine([id, FILL, FILL, FILL]);
    const evs = e.fireNext();
    expect(fired(evs, id)).toHaveLength(1);
    expect(fired(evs, id)[0].inverted).toBe(false);
  });

  it.each(nonShapers)('%s fires inverted after Invert', id => {
    const e = engine(['invert', id, FILL, FILL]);
    const evs = [...e.fireNext(), ...e.fireNext()];
    expect(fired(evs, id)).toHaveLength(1);
    expect(fired(evs, id)[0].inverted).toBe(true);
  });

  it.each(['echo', 'invert'])('%s readies itself instead of firing an effect', id => {
    const e = engine([id, FILL, FILL, FILL]);
    const evs = e.fireNext();
    expect(of(evs, 'shaper')).toEqual([{ type: 'shaper', slot: 0, card: id }]);
    expect(cards(evs)).toHaveLength(0);
  });
});

describe('Dreamforms', () => {
  it.each(cardDb.forms.map(f => [pairLabel(f), f] as const))('%s triggers', (_label, f) => {
    const e = engine([f.first, f.then, FILL, FILL]);
    const first = e.fireNext();
    expect(of(first, 'prime')).toEqual([{ type: 'prime', slot: 0, card: f.first }]);
    expect(cards(first)).toHaveLength(0);
    expect(e.primed?.card).toBe(f.first);

    const second = e.fireNext();
    const forms = of(second, 'dreamform');
    expect(forms).toHaveLength(1);
    expect(forms[0]).toMatchObject({ form: f.formId, name: f.name, first: f.first, second: f.then, slot: 1, primedSlot: 0 });
    // The fusion replaces both normal effects.
    expect(cards(second)).toHaveLength(0);
    expect(e.primed).toBeNull();
  });

  it('a card joins at most one Dreamform per cycle (Rain > Frost > Footfall)', () => {
    // Rain+Frost = Ice Rink. Frost+Footfall would be Thin Ice, but Frost is already spent.
    const evs = engine(['rain', 'frost', 'footfall', FILL]).fireLoop();
    expect(of(evs, 'dreamform').map(d => d.form)).toEqual(['ice_rink']);
    expect(fired(evs, 'footfall')).toHaveLength(1);
  });

  it('a card joins at most one reaction per cycle (Wrongway > Pursuit > Heavyfoot)', () => {
    // Wrongway+Pursuit = Neverwhere. Pursuit+Heavyfoot would be a dud, but Pursuit is spent.
    const evs = engine(['wrongway', 'pursuit', 'heavyfoot', FILL]).fireLoop();
    expect(of(evs, 'dreamform').map(d => d.form)).toEqual(['neverwhere']);
    expect(of(evs, 'dud')).toHaveLength(0);
    expect(fired(evs, 'heavyfoot')).toHaveLength(1);
  });

  it('chains of reactions resolve left to right in non-overlapping pairs', () => {
    // Updraft+Freefall = Skyfall, then Milktooth+Frost = Ivory Hail.
    const evs = engine(['updraft', 'freefall', 'milktooth', 'frost']).fireLoop();
    expect(of(evs, 'dreamform').map(d => d.form)).toEqual(['skyfall', 'ivory_hail']);
    expect(cards(evs)).toHaveLength(0);
  });

  it('both fused cards count as Casts for Avalanche', () => {
    const evs = engine(['rain', 'frost', 'moth_swarm', 'avalanche']).fireLoop();
    expect(fired(evs, 'avalanche')[0].castsBefore).toBe(3);
  });
});

describe('duds', () => {
  it.each(cardDb.duds.map(d => [pairLabel(d), d] as const))('%s cancels both cards', (_label, d) => {
    const e = engine([d.first, d.then, FILL, FILL]);
    const evs = [...e.fireNext(), ...e.fireNext()];
    expect(of(evs, 'prime')).toHaveLength(1);
    const duds = of(evs, 'dud');
    expect(duds).toHaveLength(1);
    expect(duds[0]).toMatchObject({ first: d.first, second: d.then, refund: 15, reason: d.dreamLogic });
    expect(fired(evs, d.first)).toHaveLength(0);
    expect(fired(evs, d.then)).toHaveLength(0);
    expect(of(evs, 'dreamform')).toHaveLength(0);
  });

  it('duds do not count as Casts', () => {
    const evs = engine(['frost', 'rain', 'moth_swarm', 'avalanche']).fireLoop();
    expect(fired(evs, 'avalanche')[0].castsBefore).toBe(1);
  });
});

describe('dud refund', () => {
  it('is capped at once per Loop', () => {
    const e = engine(['frost', 'rain', 'pursuit', 'wrongway']);
    const loop1 = of(e.fireLoop(), 'dud');
    expect(loop1.map(d => d.refund)).toEqual([15, 0]);
  });

  it('resets when a new Loop starts', () => {
    const e = engine(['frost', 'rain', 'pursuit', 'wrongway']);
    e.fireLoop();
    const loop2 = of(e.fireLoop(), 'dud');
    expect(loop2.map(d => d.refund)).toEqual([15, 0]);
    const loop3 = of(e.fireLoop(), 'dud');
    expect(loop3.map(d => d.refund)).toEqual([15, 0]);
  });
});

describe('normal reverse orders', () => {
  it.each(cardDb.normals.map(r => [pairLabel(r), r] as const))('%s: both fire independently, no prime', (_label, r) => {
    const evs = engine([r.first, r.then, FILL, FILL]).fireLoop();
    expect(of(evs, 'prime')).toHaveLength(0);
    expect(of(evs, 'dud')).toHaveLength(0);
    expect(of(evs, 'dreamform')).toHaveLength(0);
    expect(fired(evs, r.first)).toHaveLength(1);
    expect(fired(evs, r.then)).toHaveLength(1);
  });
});

describe('inverted cards never react', () => {
  const reacting = [...cardDb.forms, ...cardDb.duds];
  it.each(reacting.map(r => [pairLabel(r), r] as const))('Invert > %s: no prime, no reaction', (_label, r) => {
    const evs = engine(['invert', r.first, r.then, FILL]).fireLoop();
    expect(of(evs, 'prime')).toHaveLength(0);
    expect(of(evs, 'dreamform')).toHaveLength(0);
    expect(of(evs, 'dud')).toHaveLength(0);
    const first = fired(evs, r.first);
    expect(first).toHaveLength(1);
    expect(first[0].inverted).toBe(true);
    const then = fired(evs, r.then);
    expect(then).toHaveLength(1);
    expect(then[0].inverted).toBe(false);
  });
});

describe('the Loop boundary', () => {
  const reacting = [...cardDb.forms, ...cardDb.duds];
  it.each(reacting.map(r => [pairLabel(r), r] as const))('%s does not react from the last slot to the first', (_label, r) => {
    // first sits in the last slot, then sits in slot 0 of the next Loop.
    const e = engine([r.then, FILL, FILL, r.first]);
    const evs = [...e.fireLoop(), ...e.fireLoop()];
    expect(of(evs, 'prime')).toHaveLength(0);
    expect(of(evs, 'dreamform')).toHaveLength(0);
    expect(of(evs, 'dud')).toHaveLength(0);
    expect(fired(evs, r.first)).toHaveLength(2);
    expect(fired(evs, r.then)).toHaveLength(2);
  });

  it('Echo in the last slot does not repeat slot 0', () => {
    const e = engine(['rain', FILL, FILL, 'echo']);
    e.fireLoop();
    const evs = e.fireNext();
    expect(fired(evs, 'rain')).toHaveLength(1);
    expect(fired(evs, 'rain')[0].echo).toBe(false);
  });

  it('Invert in the last slot does not invert slot 0', () => {
    const e = engine(['rain', FILL, FILL, 'invert']);
    e.fireLoop();
    const evs = e.fireNext();
    expect(fired(evs, 'rain')[0].inverted).toBe(false);
  });

  it('casts counted for Avalanche reset each Loop', () => {
    const e = engine(['rain', 'moth_swarm', 'avalanche', FILL]);
    const a1 = fired(e.fireLoop(), 'avalanche')[0];
    const a2 = fired(e.fireLoop(), 'avalanche')[0];
    expect(a1.castsBefore).toBe(2);
    expect(a2.castsBefore).toBe(2);
  });
});

describe('a broken prime fires the card on its own', () => {
  it('when the primed card is swapped out', () => {
    const e = engine(['rain', 'frost', FILL, FILL], ['lamp']);
    expect(of(e.fireNext(), 'prime')).toHaveLength(1);
    e.swap('loop', 0, 'pocket', 0); // Rain leaves the Loop after priming
    const evs = e.fireNext();
    const rain = fired(evs, 'rain');
    expect(rain).toHaveLength(1);
    expect(rain[0]).toMatchObject({ broken: true, inverted: false, slot: 0 });
    expect(of(evs, 'dreamform')).toHaveLength(0);
    expect(fired(evs, 'frost')).toHaveLength(1); // Frost carries on normally
    // The primed card fires before the card in the current slot.
    expect(cards(evs).map(c => c.card)).toEqual(['rain', 'frost']);
  });

  it('when its partner is swapped out', () => {
    const e = engine(['rain', 'frost', FILL, FILL], ['lamp']);
    e.fireNext();
    e.swap('loop', 1, 'pocket', 0); // Lamp replaces Frost
    const evs = e.fireNext();
    expect(fired(evs, 'rain')[0].broken).toBe(true);
    expect(fired(evs, 'lamp')).toHaveLength(1);
    expect(of(evs, 'dreamform')).toHaveLength(0);
  });

  it('when the swap leaves a normal pair (Moth Swarm > Lamp is a Dreamform only in that order)', () => {
    const e = engine(['spit', 'lamp', FILL, FILL], ['moth_swarm']);
    expect(of(e.fireNext(), 'prime')).toHaveLength(1);
    e.swap('loop', 0, 'pocket', 0); // Moth Swarm takes Spit's slot; Spit is gone
    const evs = e.fireNext();
    expect(fired(evs, 'spit')[0].broken).toBe(true);
    expect(of(evs, 'dreamform')).toHaveLength(0);
  });

  it('a new partner swapped in still releases its own reaction', () => {
    const e = engine(['rain', 'frost', FILL, FILL], ['footfall']);
    e.fireNext();
    e.swap('loop', 1, 'pocket', 0); // Footfall replaces Frost: Rain > Footfall = Undertow
    expect(of(e.fireNext(), 'dreamform').map(d => d.form)).toEqual(['undertow']);
  });

  it('a primed card cut off by the Loop boundary fires on its own at slot 0', () => {
    const e = engine(['rain', 'frost', FILL, FILL]);
    e.fireNext(); // Rain primes
    e.next = 0; // e.g. the Loop wrapped before the partner fired
    const evs = e.fireNext();
    expect(fired(evs, 'rain')[0].broken).toBe(true);
  });
});

describe('Echo', () => {
  it('repeats the next card at 60% strength, delayed', () => {
    const evs = engine(['echo', 'rain', FILL, FILL]).fireLoop();
    const rain = fired(evs, 'rain');
    expect(rain.map(r => [r.strength, r.echo])).toEqual([[1, false], [0.6, true]]);
    expect(rain[1].delay).toBeGreaterThan(0);
  });

  it('never duplicates a Dreamform and carries over past the pair', () => {
    const evs = engine(['echo', 'rain', 'frost', 'moth_swarm']).fireLoop();
    expect(of(evs, 'dreamform')).toHaveLength(1);
    const moth = fired(evs, 'moth_swarm');
    expect(moth.map(m => m.strength)).toEqual([1, 0.6]);
  });

  it('carries over past a dud too', () => {
    const evs = engine(['echo', 'frost', 'rain', 'moth_swarm']).fireLoop();
    expect(of(evs, 'dud')).toHaveLength(1);
    expect(fired(evs, 'moth_swarm')).toHaveLength(2);
  });

  it('never duplicates a Shaper: Echo skips over Invert', () => {
    const evs = engine(['echo', 'invert', 'rain', FILL]).fireLoop();
    expect(of(evs, 'shaper')).toHaveLength(2);
    const rain = fired(evs, 'rain');
    expect(rain).toHaveLength(2);
    expect(rain.every(r => r.inverted)).toBe(true);
  });

  it('echoes a Payoff', () => {
    const evs = engine(['echo', 'avalanche', FILL, FILL]).fireLoop();
    expect(fired(evs, 'avalanche').map(a => a.strength)).toEqual([1, 0.6]);
  });

  it('echo repeats do not count as extra Casts', () => {
    const evs = engine(['echo', 'rain', 'avalanche', FILL]).fireLoop();
    expect(fired(evs, 'avalanche')[0].castsBefore).toBe(1);
  });
});

describe('Invert', () => {
  it('skips over Echo to reach the next eligible card', () => {
    const evs = engine(['invert', 'echo', 'rain', FILL]).fireLoop();
    const rain = fired(evs, 'rain');
    expect(rain).toHaveLength(2);
    expect(rain.every(r => r.inverted)).toBe(true);
  });

  it('two Inverts in a row do not cancel out', () => {
    const evs = engine(['invert', 'invert', 'rain', FILL]).fireLoop();
    expect(fired(evs, 'rain')[0].inverted).toBe(true);
  });

  it('inverted Avalanche counts Casts after it', () => {
    const evs = engine(['invert', 'avalanche', 'rain', 'moth_swarm']).fireLoop();
    const a = fired(evs, 'avalanche')[0];
    expect(a.inverted).toBe(true);
    expect(a.castsAfter).toBe(2);
  });
});

describe('silence (Shusher)', () => {
  it('cancels the next card', () => {
    const e = engine(['rain', FILL, FILL, FILL]);
    e.silenceNext();
    const evs = e.fireNext();
    expect(of(evs, 'silenced')).toEqual([{ type: 'silenced', slot: 0, card: 'rain' }]);
    expect(cards(evs)).toHaveLength(0);
    expect(e.silenced).toBe(false);
  });
});

describe('timing and reordering', () => {
  it('fires one slot per pulse, left to right, then repeats', () => {
    const e = engine(['rain', 'lamp', 'moth_swarm', FILL]);
    const order: number[] = [];
    for (let k = 0; k < 6 * 60; k++) {
      for (const ev of e.tick(1 / 60)) if (ev.type === 'pulse') order.push(ev.slot);
    }
    // 6 seconds at a 0.6 s pulse ≈ 10 slots (allow for float rounding at the last frame).
    expect(order.length).toBeGreaterThanOrEqual(9);
    expect(order.length).toBeLessThanOrEqual(10);
    expect(order.slice(0, 9)).toEqual([0, 1, 2, 3, 0, 1, 2, 3, 0]);
  });

  it('reordering does not reset the timer or re-fire spent slots', () => {
    const e = engine(['rain', 'lamp', 'moth_swarm', FILL]);
    e.fireNext();
    e.fireNext();
    e.tick(0.3);
    const before = { next: e.next, timer: e.timer };
    e.swap('loop', 0, 'loop', 3);
    expect({ next: e.next, timer: e.timer }).toEqual(before);
    const evs = e.fireNext();
    expect(cards(evs)[0].slot).toBe(2);
  });

  it('moving a Pocket card to an empty Pocket space keeps the Loop full', () => {
    const e = engine(['rain', 'lamp', 'moth_swarm', FILL], ['frost']);
    expect(e.swap('loop', 0, 'pocket', 2)).toBe(false); // can't empty a Loop slot
    expect(e.slots).toHaveLength(4);
    expect(e.swap('loop', 0, 'pocket', 0)).toBe(true);
    expect(e.slots[0].id).toBe('frost');
    expect(e.pocket[0].id).toBe('rain');
  });

  it('a full Pocket replaces its top card', () => {
    const e = engine([FILL], ['rain', 'frost', 'lamp']);
    e.addToPocket('echo');
    expect(e.pocket.map(c => c.id)).toEqual(['frost', 'lamp', 'echo']);
  });
});

describe('src/loop stays engine-only', () => {
  it('has no Phaser imports', () => {
    const files = import.meta.glob('./*.ts', { query: '?raw', import: 'default', eager: true }) as Record<string, string>;
    expect(Object.keys(files).length).toBeGreaterThan(2);
    for (const [path, src] of Object.entries(files)) {
      expect(src, path).not.toMatch(/from\s+['"]phaser['"]/);
    }
  });
});
