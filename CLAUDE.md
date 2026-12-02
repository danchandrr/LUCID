# Lucid

A top-down action roguelike for phones and Steam, played in landscape. You play the Sleeper, who can't wake up, fighting through surreal dreams. Combat runs on a **Loop**: a row of cards that fire automatically, left to right, in the order the player sets. Card order changes the outcome: neighboring pairs can fuse into a **Dreamform** or misfire into a **dud**.

Full design: `GAME_PLAN.md`. Card data: `design/cards.json`. Original approved prototype: `reference/feel-test-v2.html`.

## People and roles

- **Daniel** is the game designer and playtester. He owns the world, the feel and the cards, and he writes the allies' lines. He is a doctor working hospital shifts, so sessions are short and irregular, and he mostly playtests on his **iPhone**.
- **Claude** writes the code, card logic, balance simulations and placeholder art, and acts as a co-designer.
- Daniel wants **honest, direct feedback** on design choices, not reassurance. When a creative decision is open, offer 2–4 concrete options and say which you'd pick.
- Every session should end with a **playable build** he can open on his iPhone and a 3–5 line changelog.

## Source of truth

1. **`design/cards.json`**, exported from Daniel's `design/Lucid_Prototype.xlsx`, holds the 20 cards, 12 Dreamforms, 10 duds, 2 normal reverse orders and 14 combat rules. **Don't change a card's design or a combat rule without asking Daniel.** Tuning numbers is fine; say what you changed. Where it conflicts with "Daniel's decisions" below, the decisions win, so update cards.json to match.
2. `GAME_PLAN.md` holds the vision, run structure, allies, progression and roadmap.
3. `design/card-ideas.md` has extra card ideas Daniel wrote that are **not built yet**. Treat them as proposals, not specs.
4. `reference/feel-test-v2.html` is the prototype Daniel tested and approved ("feels good enough"). Every build must match its feel: movement speed, dash, slow motion, pulse rate and controls.

## Current state (updated Dec 2, 2026)

- The feel test passed its gate. **Phase 2: the first dream layer** is next: 5 rooms, doors, about 20 cards and 1 Nightmare boss.
- **Session 1 was built in Phaser 3 + TypeScript** (`src/`), from an earlier version of this plan. **We have since decided to move to Godot 4** (see Tech decisions).
  - The Phaser build stays in the repo as a working reference until the Godot port matches it. Don't add features to it.
  - The TypeScript Loop engine (`src/loop/engine.ts`) and its tests (`engine.test.ts`, `src/sim/world.test.ts`) are the **spec for the GDScript port**. Port the logic and the tests together.
  - Once the Godot build matches the Phaser one and Daniel confirms it on his iPhone, move `src/`, `package.json` and the Vite files into `legacy/phaser/`, or delete them if he agrees.
- Combat rules (from cards.json, with Daniel's decisions applied):
  - The first card of a pair **primes**, shown with a gold glow. The second card releases the Dreamform or the dud.
  - **A Dreamform replaces both cards' normal effects.**
  - **A dud: the first card fires normally and only the second card fizzles.** It refunds 15 Lucidity, at most once per Loop. Show it as "[second card] fizzled: [dream logic]".
  - Each card joins at most one Dreamform per cycle. Shapers and pairs don't cross from the last slot back to the first.
  - Inverted cards never react. Invert and Echo skip over shapers to reach the next eligible card.
  - Echo repeats the next card at 60% strength and never duplicates a Dreamform.
  - If the player reorders after a card primes and the pair breaks, the primed card fires on its own.
- **Daniel's decisions (Dec 2).** These are not built yet; the reference and the Phaser build still use the old rules.
  - Effects that lasted "until the next card fires" (e.g. Heavyfoot) now last **until the Loop ends**. Check every card for this.
  - Cards that would do nothing alone get a **small fallback effect**, always clearly weaker than the real one. Starting values to tune:
    - Freefall with nothing airborne: a slam around the Sleeper (8 damage, radius 60).
    - Inverted Rain with nothing soaked: a steam puff (5 damage, radius 70).
    - Inverted Frost with nothing frozen: a cold burst (6 damage, radius 80, brief chill).
    - Inverted Updraft with nothing airborne: pins the nearest enemy for 0.5 s.
    - Inverted Footfall after standing still: a 1 s shield.
    - Any other card that can still produce no effect gets a similar fallback. List them for Daniel.
  - Duds fizzle only the second card (above).
- Choices Claude made where the sheet left questions open. Confirm or revise these with Daniel:
  - A missing previous target falls back to the nearest enemy.
  - Both cards in a fused pair count as Casts for Avalanche and Hallways.
  - Echo before a primed pair carries over to the next card after the pair.
  - Avalanche and Hallways always get at least 1 boulder or hop.
  - Hallways is a door-bolt that chains between enemies.
  - A ranged enemy, the Starer, was added so the inverted shield cards have shots to block.
  - Reduced crowd control on bosses isn't built yet, because there are no bosses.
- Still open: **readability**. There are a lot of status markers on a phone screen, so make them clear and check them in iPhone Safari.

## Tech decisions (decided Dec 2)

- **Engine: Godot 4 (latest stable, standard version, not .NET), GDScript only.** Godot can't make web builds from C#, and web builds are how Daniel playtests. Godot builds natively for Steam, iPhone and Android, keeps real-time 3D characters possible, has no revenue share, and its plain-text project files suit Claude Code.
- **Daniel uses an iPhone and has no Mac.**
  - **Daily playtests:** a single-threaded Godot **web export**, so it doesn't need special server headers. It deploys automatically to **GitHub Pages** on every push to `main`, and Daniel opens the link in iPhone Safari, anywhere. Keep the web build light enough to run smoothly in Safari. Check this early; if it can't, tell Daniel and propose TestFlight sooner.
  - **Native iPhone builds later:** GitHub Actions macOS runners plus fastlane, uploading to TestFlight. This needs an Apple Developer account, so don't set it up until Daniel asks.
  - **Android:** a standard Godot export; he can install the file directly.
- **Steam (first commercial launch):**
  - Windows plus Linux builds; the Linux build also covers **Steam Deck**.
  - No Mac build at launch, since it needs Apple signing; add it later through cloud macOS runners if wanted.
  - Steam features (achievements, cloud saves) come from **GodotSteam**, added near launch, not now.
- **The Loop engine is pure GDScript with no scene or Node dependencies** (`res://loop/`, `RefCounted` classes). It takes the card order and game events and outputs effects. It's unit-tested headless with **GUT**, and a headless simulator can run thousands of Loops for balance reports.
- **Content is data.** `design/cards.json` is loaded at runtime. Card, Payoff and Dreamform behavior goes in registries keyed by id. Adding a card should never require editing engine code.
- **Seeded RNG**, so runs and bugs can be replayed.
- **Saving** goes to `user://` between rooms, since closing the game mid-run must be safe.

## Art direction (decided Dec 2)

- **Hades-style:** hand-painted 2D environments, with **3D characters pre-rendered to 2D sprite sheets (8 directions)**. Real-time 3D characters stay possible later in Godot.
- Use placeholder shapes for now, behind a sprite/animation layer, so placeholders can be swapped for sprite sheets without code changes. Plan each character's animation set: idle, run, dash, hit, death, and cast poses where needed.
- Daniel will hire an artist **after Phase 2 passes its gate**. First comes a style test: the Sleeper (concept, model, 4 animations) plus one painted room. That art also becomes the Steam store image.
- If any AI-generated art or audio ever ships, Steam requires a public disclosure on the store page. Ask Daniel before using any.

## Input (decided Dec 2): touch, mouse + keyboard, and controller

Lucid ships on iPhone, Android and Steam (Windows and Linux, including Steam Deck), so every input method must be fully playable. Build **one input layer**: game code reacts to actions (move, dash, slow time, select card, swap card, confirm, back), never to specific devices. Touch stays the primary design target.

- **Touch:** floating joystick on the left half of the screen; tap the right half or the DASH button to dash; hold and drag a card to slow time and reorder. The Loop strip sits at the bottom center; the Pocket column sits above DASH.
- **Mouse + keyboard:**
  - Move with WASD or the arrow keys; dash with Space or Shift.
  - Click and drag a card to slow time and reorder. Holding right mouse or Q slows time without dragging.
  - Number keys 1–8 select a Loop slot and Z/X/C select a Pocket slot. Select two slots to swap them.
- **Controller (Xbox / PlayStation / Steam Deck layouts):**
  - Left stick moves; A/Cross dashes.
  - Hold the left trigger to slow time. While held, the D-pad moves a cursor across the Loop and Pocket. A/Cross picks up a card, and A/Cross again drops it, swapping with the card in that slot. Release the trigger to resume.
- **Rules for every input method:**
  - The input method switches automatically to whatever was used last, and on-screen hints (button icons, "drag" vs "press") change to match.
  - Every menu and reward screen must work with a controller only and with a keyboard only.
  - Bindings live in one data file. A remapping screen in options is required before the Steam release.
- **Slow motion:** time at 10%. It drains Lucidity at 35/s and refills at 4/s.
- **Tests:** GUT tests for the input layer, so the same action sequence (select slot 2, swap with slot 4, release) produces the same Loop order from touch, mouse, keyboard and controller.

## Tooling on Daniel's PC (Windows)

- Node.js and git are **portable** installs in `D:\claude\tools`, not on the system PATH. `dev.ps1` adds them and runs the Phaser dev server. For other commands, prefix PATH with `D:\claude\tools\node-v26.14.0-win-x64;D:\claude\tools\mingit\cmd`.
- Install **Godot 4** the same way, as a portable folder in `D:\claude\tools`, with the export templates. Add a helper script (e.g. `godot.ps1`) for running tests, the editor and exports, and record its path here.

## Working conventions

- Keep a playable build at all times. After each change, push so GitHub Pages redeploys, and give Daniel the playtest link.
- Use git, with small commits and clear messages. Tag each build Daniel playtests.
- Add GUT tests for every new card, reaction, combat rule and input action. Run them headless before every push. CI runs them too.
- Keep the code layout split three ways: `res://loop/` (Loop engine, pure), `res://sim/` (arena simulation: player, enemies, waves, effects; pure, seeded, headless-testable) and the scenes (rendering, input and UI only).
