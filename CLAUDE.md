# Lucid

A top-down action roguelike for phones and Steam, played in landscape. You play the Sleeper, who can't wake up, fighting through surreal dreams. Combat runs on a **Loop**: a row of cards that fire automatically, left to right, in the order the player sets. Card order changes the outcome: neighboring pairs can fuse into a **Dreamform** or misfire into a **dud**.

Full design: `GAME_PLAN.md`. Card data: `design/cards.json`. Original approved prototype: `reference/feel-test-v2.html`. Art direction: `design/art/` (visual bible, character sheets). Cast and lore: `design/lore/dream-bestiary-v1.md`.

## People and roles

- **Daniel** is the game designer and playtester. He owns the world, the feel and the cards, and he writes the allies' lines. He is a doctor working hospital shifts, so sessions are short and irregular, and he mostly playtests on his **iPhone**.
- **Claude** writes the code, card logic, balance simulations and placeholder art, and acts as a co-designer.
- Daniel wants **honest, direct feedback** on design choices, not reassurance. When a creative decision is open, offer 2–4 concrete options and say which you'd pick.
- Every session should end with a **playable build** he can open on his iPhone and a 3–5 line changelog.

## Source of truth

1. **`design/cards.json`**, exported from Daniel's `design/Lucid_Prototype.xlsx`, holds the 20 cards, 12 Dreamforms, 10 duds, 2 normal reverse orders and 14 combat rules. **Don't change a card's design or a combat rule without asking Daniel.** Tuning numbers is fine; say what you changed. Where it conflicts with "Daniel's decisions" below, the decisions win, so update cards.json to match.
2. `GAME_PLAN.md` holds the vision, run structure, allies, progression and roadmap.
3. `design/art/visual-bible-v1.md` and `design/art/character-sheets-v1.md` are the art direction source of truth: palette, shape language, camera, readability gate, Loop visual grammar. `design/lore/dream-bestiary-v1.md` holds the cast (49 entries with sources). Its guardrails are binding.
4. `design/card-ideas.md` has extra card ideas Daniel wrote that are **not built yet**. Treat them as proposals, not specs.
5. `reference/feel-test-v2.html` is the prototype Daniel tested and approved ("feels good enough"). Every build must match its feel: movement speed, dash, slow motion, pulse rate and controls.
6. `design/decisions-from-chat.md` collects decisions from Daniel's planning chat (Claude in claude.ai appends them). **At the start of every session, merge any entries not yet marked merged into this file, then mark them merged.** Don't edit that file otherwise.

## Current state (updated Dec 2, 2026)

- The feel test passed its gate. **Phase 2: the first dream layer** is next: 5 rooms, doors, about 20 cards and 1 Nightmare boss.
- **Session 1 was built in Phaser 3 + TypeScript** (`src/`), from an earlier version of this plan. **We have since decided to move to Godot 4** (see Tech decisions).
  - The Phaser build stays in the repo as a working reference until the Godot port matches it. Don't add features to it.
  - The TypeScript Loop engine (`src/loop/engine.ts`) and its tests (`engine.test.ts`, `src/sim/world.test.ts`) are the **spec for the GDScript port**. Port the logic and the tests together.
  - **Session 2 (Dec 2) ported it to Godot 4.7.2:** `loop/`, `sim/`, the feel test in `game/`, GUT tests in `test/`, web export + GitHub Pages CI. The TypeScript code still uses the pre-Dec 2 rules; the GDScript code is now the source of truth for behavior.
  - Once the Godot build matches the Phaser one and Daniel confirms it on his iPhone, move `src/`, `package.json` and the Vite files into `legacy/phaser/`, or delete them if he agrees.
- Combat rules (from cards.json, with Daniel's decisions applied):
  - The first card of a pair **primes**, shown with a gold glow. The second card releases the Dreamform or the dud.
  - **A Dreamform replaces both cards' normal effects.**
  - **A dud: the first card fires normally and only the second card fizzles.** It refunds 15 Lucidity, at most once per Loop. Show it as "[second card] fizzled: [dream logic]".
  - Each card joins at most one Dreamform per cycle. Shapers and pairs don't cross from the last slot back to the first.
  - Inverted cards never react. Invert and Echo skip over shapers to reach the next eligible card.
  - Echo repeats the next card at 60% strength and never duplicates a Dreamform.
  - If the player reorders after a card primes and the pair breaks, the primed card fires on its own.
- **Daniel's decisions (Dec 2).** Built in the Godot version (session 2) with GUT tests; the reference and the Phaser build still use the old rules. Extra fallback added: Catchup always refills at least 15%. Still without a fallback (range-dependent, need Daniel's call): normal Frost, Heavyfoot, inverted Wrongway and inverted Freefall with nobody in range.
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

## Cast and Phase 2 roster (decided Dec 2)

**Direction:** dream figures from many cultures and texts (the bestiary), not a single Greek pantheon, to avoid being read as a Hades clone. Story frame: undecided; Daniel will settle it later. One option on the table: the Sleeper's mind borrows from every dream humanity has had.

**Bestiary guardrails (binding):**
- Telegraph every slot disruption before it happens. **Never shuffle or randomly reorder the Loop.** Never force unavoidable damage.
- Folklore is cultural belief, not a medical explanation of sleep paralysis. Literary figures use the original texts only, never film or franchise likenesses.
- Living traditions need respectful adaptation and cultural review.

**Phase 2 builds one realm only. Leave the rest of the bestiary alone.**
- **Realm boss: Phobetor** (pursuit), **approved** (`design/art/phobetor-concept-v2-ai.png`). **One body with three attack modes**, each with anticipation, attack and recovery, and a **ground marker shown first**:
  - **Lunge:** a long, narrow wedge.
  - **Leap/pounce:** a circle at the landing spot.
  - **Claw sweep:** a wide arc in front; punishes standing still.
  - Scale **2× the Sleeper** (~100 px). **No zone that slows the player.** The bestiary's three-form version (charger, flying hunter, serpent) is postponed.
  - It tests movement, dash timing and crowd control. Countered by Heavyfoot and Updraft.
- **Enemies** (the current placeholders become these). Looks are **approved** from `design/art/enemies-concept-v2-ai.png` as silhouette and look references; behavior comes from this table, not from captions on the sheet:

| Current placeholder | Becomes | Look and scale (Sleeper = 1.0×) | Behavior |
|---|---|---|---|
| Charger | **Mare, the Shadow Rider** | A gaunt, hunched rider with **no horse**, straddling its own stretched shadow, steering with long braided hair-reins. ~1.1×. In game, draw the long shadow on the ground as part of the silhouette; the braids are too small to read at 50 px. | One job only: the reins snap taut (the tell), then it **charges in a straight line**. Dash sideways on the tell. No cone (that's Alp's) and no weight effect (that's Tindihan's). |
| Wisp | **Oneiroi swarm** | Small, pale winged masks, ~0.4× each. | After a visible wind-up, mimics a **small version of the player's last Cast**. Area damage clears them. **No chain explosions.** |
| Starer | **Alp, the Crouching Weight** | Low and wide, ~0.8× tall, with **one enormous flat hand**. | Presses the hand down and sends a **narrow pressure cone** forward, marked first. Move out of the cone; punish its recovery. |
| Snorer | **Old Hag, the Spinner** | A faceless draped figure, ~1.0×, holding an **oversized spindle**. | Spins a **shadow circle** that slows movement until its **center knot** is struck. |
| Shusher | **Makura-gaeshi** | A living pillow, ~0.5×. | Throws a spinning pillow. On hit it marks **one Loop slot with a flip symbol**, previewed on the slot, and that slot fires inverted once. An inverted card never reacts, so it can break a Dreamform; that's the point. **It never reverses movement controls.** |

- **Ally: Baku, in two forms (decided Dec 2):**
  - **Small Baku, the companion:** 0.65× the Sleeper's shoulder height. Travels with the Sleeper and eats one cursed dream hazard per encounter, or removes one negative slot modifier. This is the only form in Phase 2.
  - **Big Baku, at the home base (hub):** a large, stationary resident. Not built in Phase 2.
- **Concept references** (AI-generated, for direction only; never ship them, since Steam requires disclosing AI art):
  - `design/art/sleeper-concept-v2-ai.png`: the current Sleeper. Knee-length blue-grey coat with one long left tail, ivory shirt, charcoal trousers, boots, a cyan thread on the left wrist (the only cyan), gold mega mendung / kawung / crescent embroidery. v1 is superseded.
  - `design/art/baku-concept-v2-ai.png`: the current Baku, both forms. Tapir-like, cream / blue-grey / lavender / gold, an amber feeding glow, Indonesian textile motifs. v1 is superseded.
  - `design/art/phobetor-concept-v2-ai.png`: Phobetor, approved.
  - `design/art/enemies-concept-v2-ai.png`: Mare, Alp, Old Hag, the Oneiroi swarm and Makura-gaeshi, approved as silhouette and look references (behavior comes from the table above).
  - `design/art/enemy-lineup-readability-v1.png`: all of the above at true relative game scale.
  - **Proportions (decided Dec 2): realistic, ~6.5 heads tall,** as in the turnaround and the character sheet. **Not chibi:** ignore the small chibi sprites at the bottom of the v2 sheet. Readability at ~50 px comes from the silhouette (knee coat, left tail, legs and boots), the cyan wrist thread and clear animation poses, not from an enlarged head. The same rule applies to every human or humanoid character.
  - Charcoal trousers almost vanish on very dark floors, and so do the dark parts of the enemies' bodies, so keep walkable floors mid-value (as the bible says) and give characters a modest rim light.
- **Readability (from the lineup test):** the shapes are distinct at game scale. Keep them: tall pillar (Sleeper), wide trailing rider (Mare), dome with a hand (Alp), triangle with a diagonal spindle (Hag), a cluster (Oneiroi), a square (Makura), a giant (Phobetor). Mare and Phobetor share a bird-skull mask, which reads as "Phobetor's brood"; fine, as long as size keeps them apart.
- Each enemy keeps "one exaggerated feature" per the visual bible. The approved looks above replace Claude's session 3 proposals on the visual-bible page (`game/bible/proposals.gd`) wherever they differ (e.g. Alp's hand, not a hat; Mare's shadow, not a mane).

**Decided Dec 2 (Daniel):**
- **Final boss: the Red King** (Carroll, *Through the Looking-Glass*, original text only): a false awakening, where you might exist only in his dream. Hypnos is no longer the final boss; whether Hypnos appears at all is undecided, so don't build him.
- **Hermes and Nyx are left out** (major Hades characters). Ole Lukøje takes the route-guide and merchant role.
- **Scope: one realm's worth at a time.** Phase 2 builds only the Phobetor realm roster above. Don't implement other bestiary entries.
- **Batibat and Dab tsog are left out of v1.**
- **Story framing is undecided;** "we'll figure the story out later." Keep lore text minimal and placeholder; don't write ally dialogue or story fragments yet.
- **Run structure, for testing:** a run is 3 layers: 2 realms drawn from the realm-boss pool, then the final realm (Red King). With only one realm built in Phase 2, test runs repeat the Phobetor realm; structure the code so realms are data and new ones slot in.
- **Add Tindihan** (Javanese: the crushing weight of sleep paralysis) to the bestiary as an Indonesian pressure enemy for a later realm. It must stay distinct from Mare (charge), Alp (cone) and Old Hag (circle). Proposed: it crawls slowly toward the Sleeper with a visible trail; if it reaches you, it settles on your shoulders and makes your **dash cooldown twice as long** until you dash-break it free (3 dashes) or Baku eats it, with a clear weight icon on the Sleeper the whole time. Confirm with Daniel before building; it isn't in Phase 2.

**Still open (ask Daniel; don't build around them yet):**
- **Camera:** the visual bible specifies a fixed orthographic three-quarter view (~40° pitch, 45° yaw). Claude recommends adopting it before more placeholder work, since it changes collision and spacing. Not yet confirmed by Daniel.
- **Live 3D vs sprites:** the bible says to test live 3D first; this file says pre-rendered sprites first. Keep placeholders flat and do the comparison when the first real model arrives.

## Tooling on Daniel's PC (Windows)

- Node.js and git are **portable** installs in `D:\claude\tools`, not on the system PATH. `dev.ps1` adds them and runs the Phaser dev server. For other commands, prefix PATH with `D:\claude\tools\node-v26.14.0-win-x64;D:\claude\tools\mingit\cmd`.
- **Godot 4.7.2** (standard) is portable in `D:\claude\tools\godot-4.7.2` (self-contained mode: `._sc_` file, settings and export templates in `editor_data\`). Web templates: single-threaded (`web_nothreads_*`).
- **`godot.ps1`** in the project root (`D:\claude\LUCID_ROGUELIKE_GAME\lucid-starter\lucid\godot.ps1`):
  - `.\godot.ps1 editor`: open the editor. `.\godot.ps1 run`: run the game.
  - `.\godot.ps1 test`: import, then run every GUT test headless. Fails on test failures **and** on script parse errors (GUT alone would skip a broken test file with only a warning).
  - `.\godot.ps1 export-web`: single-threaded web build into `build\web`. `.\godot.ps1 serve`: serve it on port 8060 on the local network.
- **CI:** `.github/workflows/playtest.yml` runs the GUT tests on every push and pull request; on `main` it exports the web build and deploys it to GitHub Pages.
- **Code layout:**
  - `loop/`: the Loop engine (`CardDb`, `LoopEngine`). Pure `RefCounted`, no scenes; a test enforces this.
  - `sim/`: the arena (`World`, `SimPlayer`, `SimEnemy`, `SeededRng`), plus `Effects` (registries of Cast, Payoff and Dreamform behavior keyed by id) and `CardText` (short on-screen text).
  - `game/`: scenes only. `main.gd` steps the world; `world_view.gd` and `hud.gd` draw; `ui/` holds the menus; `art/art.gd` is the sprite/animation layer (placeholder painters today); `ui_layout.gd` is shared by drawing and hit-testing.
  - `game/input/`: the one input layer. `bindings.json` (every binding), `bindings.gd` (loads it into InputMap), `input_router.gd` (devices to actions, tracks the last device), `loop_control.gd` (pick up, drop, swap, slow time).
  - `test/`: GUT tests mirroring `loop/`, `sim/` and `game/`.

## Working conventions

- Keep a playable build at all times. After each change, push so GitHub Pages redeploys, and give Daniel the playtest link.
- Use git, with small commits and clear messages. Tag each build Daniel playtests.
- Add GUT tests for every new card, reaction, combat rule and input action. Run them headless before every push. CI runs them too.
- Keep the code layout split three ways: `res://loop/` (Loop engine, pure), `res://sim/` (arena simulation: player, enemies, waves, effects; pure, seeded, headless-testable) and the scenes (rendering, input and UI only).
