# Lucid

A top-down action roguelike for phones (landscape). You play the Sleeper, who can't wake up, fighting through surreal dreams. Combat runs on a **Loop**: a row of cards that fire automatically, left to right, in the order the player sets. Card order changes the outcome: neighboring pairs can fuse into a **Dreamform** or misfire into a **dud**.

Full design: `GAME_PLAN.md`. Card data: `design/cards.json`. Working reference build: `reference/feel-test-v2.html`.

## People and roles

- **Daniel** is the game designer and playtester. He owns the world, the feel and the cards, and he writes the allies' lines. He is a doctor working hospital shifts, so sessions are short and irregular, and he mostly playtests on his phone.
- **Claude** writes the code, card logic, balance simulations and placeholder art, and acts as a co-designer.
- Daniel wants **honest, direct feedback** on design choices, not reassurance. When a creative decision is open, offer 2–4 concrete options and say which you'd pick.
- Every session should end with a **playable build** he can open on his phone and a 3–5 line changelog.

## Source of truth

1. **`design/cards.json`**, exported from Daniel's `design/Lucid_Prototype.xlsx`, holds the 20 cards, 12 Dreamforms, 10 duds, 2 normal reverse orders and 14 combat rules. **Don't change a card's design or a combat rule without asking Daniel.** Tuning numbers is fine; say what you changed.
2. `GAME_PLAN.md` holds the vision, run structure, allies, progression and roadmap.
3. `design/card-ideas.md` has extra card ideas Daniel wrote that are **not built yet**. Treat them as proposals, not specs.
4. `reference/feel-test-v2.html` is the single-file prototype Daniel tested and approved ("feels good enough"). Match its feel when porting: movement speed, dash, slow motion, pulse rate and controls.

## Current state (Dec 2026)

- The feel test passed its gate. We are starting **Phase 2: the first dream layer**, made of 5 rooms, doors, about 20 cards and 1 Nightmare boss.
- The reference build implements all 20 cards (normal and inverted), all 12 Dreamforms and all 10 duds, plus these combat rules:
  - The first card of a pair **primes**, shown with a gold glow. The second card releases the Dreamform or dud, which replaces both normal effects.
  - A dud cancels both cards and refunds 15 Lucidity, at most once per Loop.
  - Each card joins at most one Dreamform per cycle. Shapers and pairs don't cross from the last slot back to the first.
  - Inverted cards never react. Invert and Echo skip over shapers to reach the next eligible card.
  - Echo repeats the next card at 60% strength and never duplicates a Dreamform.
  - If the player reorders after a card primes and the pair breaks, the primed card fires on its own.
- Choices Claude made where the sheet left questions open. Confirm or revise these with Daniel:
  - A missing previous target falls back to the nearest enemy.
  - Both cards in a fused pair count as Casts for Avalanche and Hallways.
  - Echo before a primed pair carries over to the next card after the pair.
  - Avalanche and Hallways always get at least 1 boulder or hop.
  - Hallways is a door-bolt that chains between enemies.
  - A ranged enemy, the **Starer**, was added so the inverted shield cards have shots to block.
  - Reduced crowd control on bosses isn't built yet, because there are no bosses.
- Design concerns raised to Daniel, still open:
  - Readability: there are a lot of status markers on a phone screen.
  - Heavyfoot lasts only 0.6 s ("until the next card fires"). Proposed: until the Loop ends.
  - Some cards do nothing when picked alone (Freefall, inverted Rain, inverted Frost).
  - Duds cancelling both cards may discourage experimenting.

## Tech decisions

- **Phaser 3 + TypeScript + Vite.** Browser first, landscape, touch-first; keyboard (WASD + Space) for desktop testing.
- **The Loop engine is pure TypeScript with no Phaser imports** (`src/loop/`). It takes the card order and game events and outputs effects. It's unit-tested with Vitest, and a headless simulator can run thousands of Loops for balance.
- **Content is data.** Cards, Dreamforms, enemies and rooms live in JSON or TS data files. Card behavior goes in a registry keyed by card id. Adding a card should never require editing engine code.
- **Seeded RNG**, so runs and bugs can be replayed.
- **Saving** goes to local storage between rooms, since closing the app mid-run must be safe.
- **Later:** Capacitor for iOS/Android, and Steam only if the game takes off.

## Code layout

- `src/loop/`: the Loop engine (card order in, events out) and `design/cards.json` loading. Pure TS, no Phaser. Tests in `engine.test.ts`.
- `src/sim/`: the arena simulation (player, enemies, waves, Lucidity), with card, Payoff and Dreamform behavior in `effects.ts`, keyed by card id and Dreamform id. Pure TS, seeded RNG, headless-testable.
- `src/game/`: the Phaser scene, which handles input, drawing, the Loop strip, Pocket, HUD and overlays.

## Tooling on Daniel's PC

- Node.js and git are **portable** installs in `D:\claude\tools` (not on the system PATH). `dev.ps1` adds them and runs `npm run dev -- --host`. For other commands, prefix PATH with `D:\claude\tools\node-v26.14.0-win-x64;D:\claude\tools\mingit\cmd`.

## Working conventions

- Keep a playable build at all times. Run `npm run dev -- --host` so Daniel can open it on his phone over the local network, and give him the URL.
- Use git, with small commits and clear messages. Tag each build Daniel playtests.
- Add tests for every new card, reaction and combat rule in `src/loop/`.
- Use placeholder art (simple shapes and colors) until Daniel decides on an art style. That's an open question in `GAME_PLAN.md`.
- Controls (landscape): left half of the screen is a floating joystick, right half or the DASH button dashes, the Loop strip sits at the bottom center, and the Pocket column sits above DASH. Hold and drag a card to enter slow motion (time at 10%), which drains Lucidity at 35/s and refills at 4/s.
