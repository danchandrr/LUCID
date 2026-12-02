import { describe, expect, it } from 'vitest';
import { cardDb, type CardEvent, type CardId } from '../loop';
import { CARD_TEXT } from './cardText';
import { CASTS, FORMS, PAYOFFS } from './effects';
import { World } from './world';

const still = { x: 0, y: 0, m: 0 };

function arena(seed = 1): World {
  const w = new World(seed);
  w.resize(800, 400);
  w.reset();
  w.phase = 'play';
  w.wave = 1;
  // A cluster of enemies in front of the Sleeper, some already soaked/frozen/airborne,
  // so every card has something to work on.
  for (let i = 0; i < 6; i++) {
    const e = w.spawn('wisp', { x: w.P.x + 60 + i * 20, y: w.P.y + (i % 2 ? 20 : -20) });
    if (i === 1) e.wet = 2;
    if (i === 2) e.fr = 1;
    if (i === 3) e.air = 1;
  }
  w.trail = [{ x: w.P.x - 80, y: w.P.y }, { x: w.P.x - 40, y: w.P.y }, { x: w.P.x, y: w.P.y }];
  w.lastTrail = w.trail.slice();
  return w;
}

const cardEvent = (card: CardId, inverted: boolean, slot = 1): CardEvent => ({
  type: 'card', card, kind: cardDb.kind(card), slot, inverted, strength: 1, delay: 0, echo: false,
  broken: false, castsBefore: 2, castsAfter: 2, loopLength: 4,
});

describe('card behavior registry', () => {
  it('has a behavior for every Cast and Payoff, and text for every card', () => {
    for (const id of cardDb.cardIds) {
      const kind = cardDb.kind(id);
      if (kind === 'cast') expect(CASTS[id], id).toBeTypeOf('function');
      if (kind === 'payoff') expect(PAYOFFS[id], id).toBeTypeOf('function');
      expect(CARD_TEXT[id], id).toBeDefined();
    }
  });

  it('has a behavior for every Dreamform', () => {
    for (const f of cardDb.forms) expect(FORMS[f.formId!], f.formId!).toBeTypeOf('function');
  });

  const playable = cardDb.cardIds.filter(id => cardDb.kind(id) !== 'shaper');
  it.each(playable.flatMap(id => [[id, false], [id, true]] as const))('%s (inverted: %s) runs in the arena', (id, inv) => {
    const w = arena();
    expect(() => {
      w.doCard(cardEvent(id, inv));
      for (let i = 0; i < 120; i++) w.update(1 / 60, still);
    }).not.toThrow();
  });

  it.each(cardDb.forms.map(f => [f.name!, f] as const))('Dreamform %s runs in the arena', (_n, f) => {
    const w = arena();
    expect(() => {
      w.handle({ type: 'dreamform', form: f.formId!, name: f.name!, first: f.first, second: f.then, slot: 1, primedSlot: 0 });
      for (let i = 0; i < 180; i++) w.update(1 / 60, still);
    }).not.toThrow();
    expect(w.forms[f.formId!]).toBe(true);
  });

  it('every card runs with no enemies on screen', () => {
    const w = new World(3);
    w.phase = 'play';
    for (const id of playable) for (const inv of [false, true]) expect(() => w.doCard(cardEvent(id, inv))).not.toThrow();
    for (const f of cardDb.forms) expect(() => FORMS[f.formId!](w, { x: 10, y: 10 })).not.toThrow();
  });
});

describe('Lucidity', () => {
  it('a dud refunds 15, only once per Loop', () => {
    const w = arena();
    w.luc = 50;
    w.loop.slots = ['frost', 'rain', 'pursuit', 'wrongway'].map(id => w.loop.make(id));
    for (const ev of w.loop.fireLoop()) w.handle(ev);
    expect(w.luc).toBe(65);
  });

  it('slow motion drains 35/s and refills 4/s', () => {
    const w = arena();
    w.luc = 50;
    w.beginSlow();
    w.update(0.1, still);
    expect(w.luc).toBeCloseTo(46.5);
    w.endSlow();
    w.update(0.05, still);
    expect(w.luc).toBeCloseTo(46.7);
  });

  it('slow motion runs the world at 10% speed', () => {
    const w = arena();
    w.beginSlow();
    w.update(0.05, still);
    expect(w.time).toBeCloseTo(0.005);
  });
});

describe('seeded runs', () => {
  it('the same seed and inputs replay identically', () => {
    const run = (seed: number) => {
      const w = new World(seed);
      w.resize(800, 400);
      w.start();
      for (let i = 0; i < 60 * 20; i++) w.update(1 / 60, { x: Math.sin(i / 50), y: Math.cos(i / 70), m: 1 });
      return JSON.stringify({ hp: w.P.hp, x: w.P.x, y: w.P.y, e: w.enemies.map(e => [e.type, Math.round(e.x), Math.round(e.hp)]), luc: w.luc });
    };
    expect(run(42)).toBe(run(42));
  });

  it('a headless run survives a minute of play without errors', () => {
    const w = new World(7);
    w.resize(800, 400);
    w.start();
    expect(() => {
      for (let i = 0; i < 60 * 60; i++) {
        if (w.phase === 'reward') w.pickReward(w.reward!.options[0]);
        if (w.phase === 'over') w.start();
        w.update(1 / 60, { x: Math.sin(i / 40), y: Math.cos(i / 55), m: 1 });
        w.updatePops(1 / 60);
      }
    }).not.toThrow();
  });
});
