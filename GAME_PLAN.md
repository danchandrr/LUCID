# Lucid: Game Plan

Exported from the plan doc on Dec 2, 2026 and updated with decisions made since: a landscape layout, Daniel's 20-card set, the feel test passing its gate, Godot, Hades-style art, input for every device, and the release order.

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
- **Dreamforms:** some neighboring pairs fuse into a named combo when they fire in the right order. The reverse order is often a **dud**: the first card fires normally, the second fizzles, and you get some Lucidity back.
- **Slow motion:** hold and drag a card. Time drops to 10% while you reorder. This drains **Lucidity**, which refills over time, from kills and from duds.
- The full card set, reactions and combat rules are in `design/cards.json` (from Daniel's spreadsheet). The v1 target is about 60 cards and 25 Dreamforms.

## Controls

Every platform is fully playable with its own input. The full scheme is in CLAUDE.md.

- **Touch (landscape):**
  - Left thumb: a floating joystick on the left half of the screen.
  - Right thumb: tap the right half or the DASH button.
  - Hold and drag a card to slow time and reorder.
- **Mouse + keyboard:** WASD to move, Space to dash, drag cards with the mouse, number keys to swap slots.
- **Controller / Steam Deck:** left stick to move, A to dash, hold the left trigger to slow time and use the D-pad to swap cards.
- Dash gives brief invulnerability and has a 1.5 s cooldown. Aiming is automatic: cards target the nearest enemy unless the card says otherwise.

## Cast

The cast comes from dream figures across cultures and literature: see `design/lore/dream-bestiary-v1.md` (12 bosses, 13 enemies, 24 allies, with sources). Story frame: the Sleeper's mind borrows from every dream humanity has had.

**Decided:** the final boss is the Red King. Hermes, Nyx, Batibat and Dab tsog are left out of v1. Tindihan (Javanese) is added as a pressure enemy for a later realm.

**Phase 2 (one realm):**
- **Boss:** Phobetor, a pursuit boss that cycles three forms.
- **Enemies:** Mare (charges after a countdown), the Oneiroi swarm (mimics your last Cast), Alp (pressure cone), Old Hag (slowing circle), Makura-gaeshi (flips a slot to inverted, previewed).
- **Ally:** Baku.

Every enemy shows its attack before it lands. Interference with the Loop is always telegraphed, and the Loop is never shuffled at random.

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
- **Realm bosses** each test a different skill:
  - **Phobetor:** pursuit, movement.
  - **Phantasos:** falling and wrong doors, placement.
  - **Queen Mab:** desire, target priority.
  - **Morpheus:** identity, reordering.
  - **Final realm: the Red King.** A false awakening: you might only exist in his dream.

Each run draws 2 realms from the pool, then the final realm. During testing, only the Phobetor realm exists.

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

## Tech and art (decided)

- **Engine:** Godot 4, GDScript. It builds natively for Steam, iPhone and Android. Daily playtests use a web build on GitHub Pages, opened in iPhone Safari. Native iPhone builds come later, through GitHub's cloud Macs and TestFlight. Session 1 was built in Phaser; it stays as a reference until the Godot port matches it.
- **Art:** Hades-style. Hand-painted 2D environments with 3D characters, pre-rendered to sprites for now; real-time 3D stays possible. The plan is to hire an artist after Phase 2, starting with a style test (the Sleeper plus one room).

## Release plan

1. **Web builds** for playtesting (now).
2. **Public demo** on itch.io, and a **Steam "Coming Soon" page** to collect wishlists (needs the artist's store image).
3. **Steam Next Fest** with a free demo.
4. **Steam launch:** Windows plus Linux/Steam Deck. The Steam Direct fee is $100 per game, returned after $1,000 in sales.
5. **iPhone and Android** after Steam.

## Roadmap

1. **Feel test:** done. One room, movement, dash, the Loop, 20 cards. **Gate passed:** "reordering the Loop is fun."
2. **First layer:** port to Godot 4 (GDScript) with a tested Loop engine and web builds for iPhone playtesting, then 5 rooms, doors, about 20 cards and 1 Nightmare boss. **Gate passed on playtest-019:** you want one more run.
3. **Sanctuary hub (Phase 3):** 3 allies, story fragments, saving. Gate: allies pull you back in.
4. **Full dream:** 3 layers, real art, 60 cards, Restless Nights. Gate: friends replay it without being asked.
5. **Public demo:** itch.io, gather feedback, then the app stores.

## Open questions

- **Pulse speed:** fixed, or speeding up over a run?
- **Reordering:** only in slow motion, or also freely between rooms?
- **Allies in combat:** hub-only, or a brief card in fights?
- **The truth:** why can't the Sleeper wake? Daniel decides.
- **Name:** "Lucid" is a working title.
