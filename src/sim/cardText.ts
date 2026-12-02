// Short on-screen text for each card, carried over word for word from the reference build.
// The full design text lives in design/cards.json.
import type { CardId } from '../loop';

export const CARD_TEXT: Record<CardId, { d: string; di: string }> = {
  moth_swarm: { d: 'Moths hunt lit-up enemies first', di: 'Moths circle you and block shots' },
  rain: { d: 'Soaks enemies: next area hit ×1.5', di: 'Boils soaked enemies into steam' },
  frost: { d: 'Chills nearby; freezes soaked enemies', di: 'Shatters frozen enemies for burst damage' },
  lamp: { d: 'Lights enemies up: next hit on them ×1.5', di: 'Darkness hides you briefly' },
  falling_piano: { d: 'Crushes the target; double vs immobilized', di: 'Launches enemies into the air' },
  mirror_step: { d: 'A reflection becomes the next Cast’s origin', di: 'Next Cast fires from its own target' },
  echo: { d: 'Next eligible card repeats at 60%', di: '(cannot be inverted)' },
  invert: { d: 'Next eligible card does its opposite', di: '(cannot be inverted)' },
  avalanche: { d: '+1 boulder per Cast before it this Loop', di: '+1 boulder per Cast after it' },
  first_light: { d: 'Lights up enemies; much longer if first', di: 'Hides you; much longer if last' },
  updraft: { d: 'Launches enemies, preferring the last Cast’s targets', di: 'Pins airborne enemies to the ground' },
  freefall: { d: 'Slams airborne enemies into the ground', di: 'Bounces nearby enemies into the air' },
  milktooth: { d: 'Teeth hazards where the last Cast landed', di: 'Teeth guard you from shots' },
  spit: { d: 'Shards converge on the last Cast’s targets', di: 'Shards burst outward in a ring' },
  wrongway: { d: 'Swaps the last target with another enemy', di: 'Shoves nearby enemies far away' },
  hallways: { d: 'A door-bolt hops enemies: +1 hop per Cast before it', di: '+1 hop per Cast after it' },
  heavyfoot: { d: 'Nearby enemies crawl until the next card fires', di: 'You lurch away from danger' },
  pursuit: { d: 'A shadow hunts the last Cast’s target', di: 'A decoy runs off and draws enemies' },
  footfall: { d: 'Your steps since the last card explode', di: 'If you moved: a one-hit shield' },
  catchup: { d: 'Refills dash; more near the Loop’s end', di: 'Refills dash; more near the start' },
};
