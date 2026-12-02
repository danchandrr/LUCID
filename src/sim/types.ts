export interface Pt { x: number; y: number }

export type EnemyType = 'wisp' | 'charger' | 'shusher' | 'snorer' | 'starer';

export interface Enemy extends Pt {
  type: EnemyType;
  r: number; sp: number; col: string;
  hp: number; max: number; flash: number;
  /** Charger state machine. */
  st: 'chase' | 'wind' | 'dash' | 'rest';
  wt: number; lx: number; ly: number;
  /** Shusher silence charge. */
  sh: number;
  /** Snorer fuse. */
  life: number;
  /** Wander angle. */
  wa: number;
  /** Starer shot cooldown. */
  cd: number;
  // statuses (seconds left)
  wet: number; exp: number; air: number; pin: number; fr: number; chill: number;
  heavy: number; stun: number; slide: number; svx: number; svy: number;
  ban: number; banTo: Pt | null;
  /** Contact-damage cooldown (world time). */
  oc: number;
  /** Whirlpool tick accumulator. */
  wh: number;
  dead: boolean;
}

export interface Player extends Pt {
  r: number; hp: number;
  /** Invulnerability seconds. */
  inv: number;
  /** Dash time left. */
  dt: number;
  /** Dash cooldown. */
  dcd: number;
  /** Facing. */
  fx: number; fy: number;
  hidden: number; shield: number;
  lurch: number; lx: number; ly: number;
}

export interface Proj extends Pt {
  kind: 'moth' | 'shard' | 'boulder';
  vx: number; vy: number; t: number;
  hit: Set<Enemy>; dmg: number; r: number; col: string;
  /** Homing target (moths). undefined = not homing. */
  home?: Enemy | null;
  pierce?: boolean; block?: boolean; chill?: number;
}

export interface EProj extends Pt { vx: number; vy: number; t: number }

export interface Orb extends Pt {
  kind: 'moth' | 'tooth';
  a: number; t: number; dmg: number; rad: number; hp: number; lit?: boolean;
}

export interface Hazard extends Pt {
  type: 'tooth' | 'foot' | 'whirl' | 'crack';
  t: number; dmg: number; r: number;
  pts?: Pt[];
}

export interface Zone extends Pt { type: 'rain' | 'ice' | 'light'; r: number; t: number; max: number }
export interface Piano extends Pt { t: number; max: number; dmg: number; r: number }
export interface Ring extends Pt { r: number; t: number; col: string }
export interface Particle extends Pt { vx: number; vy: number; t: number; col: string }
export interface Pop extends Pt { text: string; col: string; big: boolean; t: number }
export interface Door extends Pt { t: number }
export interface Line { x1: number; y1: number; x2: number; y2: number; t: number; col: string }

export interface Ally extends Pt {
  type: 'shadow' | 'giant' | 'decoy' | 'fairy';
  t: number;
  target?: Enemy | null;
  dmg?: number;
  cd?: number;
}

/** What a Cast hit. The next Cast reads it ("the previous Cast's target"). */
export interface CastResult { target: Enemy | null; point: Pt; affected: Enemy[] }

export interface MoveInput { x: number; y: number; m: number }
