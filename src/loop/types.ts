// Pure data types for the Loop. No Phaser imports anywhere in src/loop/.

export type CardKind = 'cast' | 'shaper' | 'payoff';
export type CardId = string;
export type FormId = string;

export interface CardDef {
  id: CardId;
  name: string;
  kind: CardKind;
  dream: string;
  effect: string;
  inverted: string;
  codeId: string;
}

export type ReactionType = 'dreamform' | 'dud' | 'normal';

export interface ReactionDef {
  first: CardId;
  then: CardId;
  type: ReactionType;
  /** Dreamform name, null for duds and normal pairs. */
  name: string | null;
  result: string;
  dreamLogic: string;
  /** Stable id for a Dreamform (slug of its name), null otherwise. */
  formId: FormId | null;
}

export interface CombatRule {
  mechanic: string;
  rule: string;
}

/** A card sitting in the Loop or the Pocket. uid tells two copies of the same card apart. */
export interface CardInstance {
  id: CardId;
  uid: number;
}

export type Zone = 'loop' | 'pocket';

/** Shape of design/cards.json (exported from Daniel's spreadsheet). */
export interface RawCardsJson {
  source?: string;
  cards: Array<{
    id: string;
    name: string;
    kind: string;
    dream: string;
    effect: string;
    inverted: string;
    code_id: string;
  }>;
  reactions: Array<{
    first: string;
    then: string;
    type: string;
    name: string | null;
    result: string;
    dream_logic: string;
  }>;
  combat_rules: CombatRule[];
}
