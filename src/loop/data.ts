import raw from '../../design/cards.json';
import type { CardDef, CardId, CardKind, CombatRule, RawCardsJson, ReactionDef, ReactionType } from './types';

const KINDS: readonly CardKind[] = ['cast', 'shaper', 'payoff'];
const REACTION_TYPES: readonly ReactionType[] = ['dreamform', 'dud', 'normal'];

export const slug = (s: string): string =>
  s.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');

/** Read-only lookup tables built from design/cards.json. */
export class CardDb {
  readonly cards = new Map<CardId, CardDef>();
  readonly reactions = new Map<string, ReactionDef>();
  readonly forms: ReactionDef[] = [];
  readonly duds: ReactionDef[] = [];
  readonly normals: ReactionDef[] = [];
  readonly rules: CombatRule[];

  constructor(json: RawCardsJson) {
    for (const c of json.cards) {
      if (!KINDS.includes(c.kind as CardKind)) throw new Error(`Card ${c.id}: unknown kind "${c.kind}"`);
      if (this.cards.has(c.id)) throw new Error(`Duplicate card id ${c.id}`);
      this.cards.set(c.id, {
        id: c.id, name: c.name, kind: c.kind as CardKind, dream: c.dream,
        effect: c.effect, inverted: c.inverted, codeId: c.code_id,
      });
    }
    for (const r of json.reactions) {
      if (!REACTION_TYPES.includes(r.type as ReactionType)) throw new Error(`Reaction ${r.first}>${r.then}: unknown type "${r.type}"`);
      if (!this.cards.has(r.first) || !this.cards.has(r.then)) throw new Error(`Reaction ${r.first}>${r.then}: unknown card`);
      const def: ReactionDef = {
        first: r.first, then: r.then, type: r.type as ReactionType, name: r.name, result: r.result,
        dreamLogic: r.dream_logic, formId: r.type === 'dreamform' && r.name ? slug(r.name) : null,
      };
      const key = pairKey(r.first, r.then);
      if (this.reactions.has(key)) throw new Error(`Duplicate reaction ${key}`);
      this.reactions.set(key, def);
      (def.type === 'dreamform' ? this.forms : def.type === 'dud' ? this.duds : this.normals).push(def);
    }
    this.rules = json.combat_rules.slice();
  }

  card(id: CardId): CardDef {
    const c = this.cards.get(id);
    if (!c) throw new Error(`Unknown card ${id}`);
    return c;
  }

  kind(id: CardId): CardKind {
    return this.card(id).kind;
  }

  reaction(first: CardId, then: CardId): ReactionDef | undefined {
    return this.reactions.get(pairKey(first, then));
  }

  /** True if `first` primes when `then` sits right after it. Normal pairs never prime. */
  primes(first: CardId, then: CardId): boolean {
    const r = this.reaction(first, then);
    return !!r && r.type !== 'normal';
  }

  form(formId: string): ReactionDef | undefined {
    return this.forms.find(f => f.formId === formId);
  }

  get cardIds(): CardId[] {
    return [...this.cards.keys()];
  }
}

export const pairKey = (first: CardId, then: CardId): string => `${first}>${then}`;

export const cardDb = new CardDb(raw as RawCardsJson);
