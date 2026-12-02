# Lucid: Game Plan

Exported from the plan doc on Dec 2, 2026 and updated with decisions made since: a landscape layout, Daniel's 20-card set, and the feel test passing its gate.

## Vision

**Lucid is a top-down action roguelike for phones.** You play a Sleeper who can't wake up, exploring a different surreal dream each run. You fight with a **Loop**: a row of cards that fire on their own, in the order you set. Arrange them well and the combo snowballs. Arrange them badly and the dream misfires.

**Pillars**

- **Order is everything.** The same cards can be a masterpiece or a dud depending on their order, and breaking the game means finding the order nobody expected.
- **Skill in your thumb.** You dodge, position and choose when to slow time. A great Loop still needs good hands.
- **A dream worth exploring.** Rooms, secrets and allies are new every run, and the mystery of why you can't wake unfolds slowly.
- **Phone-first and light.** Short sessions, almost no text, no grind.

| Topic | Decision |
| --- | --- |
| Genre | Action roguelike with a card loop and exploration |
| View | Top-down, rooms as arenas, **landscape** |
| Casting | Cards fire automatically in the order you set; order changes the result, including duds; slow motion while you reorder |
| World | Surreal, dreamlike, new areas every run |
| Hero | A Sleeper who can't wake, with many allies |
| Run length | 15–20 minutes |
| Platform | Phone first, short sessions |
| Avoid | Grind without choices, heavy reading and menus |
| Team | Daniel (design) and Claude (code); passion project for now |

## The Loop

- **4 slots** to start, growing to 6–8. A pulse fires each slot in turn, about one card every 0.6 s, then starts over.
- A **Pocket** holds 3 spare cards.
- There are three kinds of card:
  - **Cast:** does something in the world.
  - **Shaper:** changes the next eligible card (Echo, Invert).
  - **Payoff:** cares about its position in the Loop.
- **Dreamforms:** some neighboring pairs fuse into a named combo when they fire in the right order. The reverse order is often a **dud** that cancels both cards and refunds some Lucidity.
- **Slow motion:** hold and drag a card. Time drops to 10% while you reorder. This drains **Lucidity**, which refills over time, from kills and from duds.
- The full card set, reactions and combat rules are in `design/cards.json` (from Daniel's spreadsheet). The v1 target is about 60 cards and 25 Dreamforms.

## Controls (landscape)

- **Left thumb:** a floating joystick anywhere on the left half of the screen.
- **Right thumb:** tap the right half or the DASH button. Dash gives brief invulnerability and has a 1.5 s cooldown.
- **Loop strip** at the bottom center; **Pocket column** above DASH.
- Aiming is automatic. Cards target the nearest enemy unless the card says otherwise.

## Enemies (built so far)

- **Wisp:** a basic chaser.
- **Charger:** shows a telegraphed line, then dashes along it.
- **Shusher:** silences your next card if it stays close.
- **Snorer:** wanders, then explodes and hurts enemies too.
- **Starer:** keeps its distance and fires slow orbs.

Every enemy shows its attack before it lands.

Planned for later:
- **Clocks:** rewind after being hit.
- **Mirrors:** copy your last card back at you.
- More enemies that attack the Loop itself.

## A run

**3 dream layers × (5 rooms + a Nightmare boss)**, about 18 rooms in 15–20 minutes. You can safely close the app between rooms.

| Layer | Dreamscapes (2 per layer to start) |
| --- | --- |
| 1. Shallow | The Endless Hallway · The Upside-Down Market |
| 2. Deep | The Drowned Classroom · The Clockwork Sea |
| 3. Abyss | The House That Remembers · The Stair Without a Top |

- **Doors** after each room show what's behind them:
  - **Card:** pick 1 of 3.
  - **Slot:** add a Loop slot (rare).
  - **Ally:** a gift or a story fragment.
  - **Secret:** no fight; hidden paths and journal pages.
  - **Rest:** heal, or Rewrite (remove or upgrade a card).
- **Exploration:** every room hides something. Curious players find more, and rushing players still finish the run.
- **Nightmare bosses** attack the Loop:
  - **The Insomniac** speeds up the pulse.
  - **The Editor** shuffles your card order.
  - **The Silence** locks a slot.

## The Sleeper and the allies

You can't wake. Everyone in the dream is a piece of your memory, and each one knows part of the reason. The story comes in one- or two-sentence fragments.

**The Bedroom (hub):** a 30-second, skippable visit between runs. Talk to allies, read journal pages and choose your starting Loop.

| Ally | Who | Gives |
| --- | --- | --- |
| The Lighthouse Keeper | Gruff, keeps you pointed the right way | Light cards |
| The Paper Kite | Playful, always up high | Movement cards |
| The Clockmaker | Nervous, obsessed with "before" | Time cards |
| The Faceless Teacher | Calm, answers with questions | Shaper cards |
| The Cat on the Stairs | Silent, goes everywhere | Shows hidden rooms |

Each ally has about 10 fragments, and their trust widens your card pool. The full truth comes after enough fragments and an Abyss win. That's the credits moment, not the end of play.

## Progression without grind

- **Discovery:** cards enter the pool when found, Dreamforms are logged in the journal, and the journal shows what's still undiscovered.
- **Choose a memory:** after each boss, pick 1 of 2 unlocks: a dreamscape, a starting slot or a starting card.
- **Ally trust:** shaped by who you choose to visit.
- **Restless Nights:** optional difficulty rules you can stack after a first win.
- **None of these:** daily rewards, stamina timers or paid upgrades.

## Roadmap

1. **Feel test:** done. One room, movement, dash, the Loop, 20 cards. **Gate passed:** "reordering the Loop is fun."
2. **First layer (current):** port to Phaser and TypeScript with a tested Loop engine, 5 rooms, doors, about 20 cards and 1 Nightmare boss. Gate: you want one more run.
3. **Bedroom hub:** 3 allies, story fragments, saving. Gate: allies pull you back in.
4. **Full dream:** 3 layers, real art, 60 cards, Restless Nights. Gate: friends replay it without being asked.
5. **Public demo:** itch.io, gather feedback, then the app stores.

## Open questions

- **Art style:** pixel art, soft painterly, or flat shapes with strong silhouettes?
- **Pulse speed:** fixed, or speeding up over a run?
- **Reordering:** only in slow motion, or also freely between rooms?
- **Allies in combat:** hub-only, or a brief card in fights?
- **The truth:** why can't the Sleeper wake? Daniel decides.
- **Name:** "Lucid" is a working title.
