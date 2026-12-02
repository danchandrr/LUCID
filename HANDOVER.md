# Lucid: development handover (Dec 2, 2026)

This file hands development from Claude Code to OpenAI Codex.

- **`CLAUDE.md` stays the binding source of truth** for design decisions and conventions. It was written for Claude, and every rule in it applies to Codex.
- `AGENTS.md` is the short version of the rules.
- This file adds the state of the work, the Godot architecture and the context from planning chats that isn't in the repo elsewhere.

---

## 1. The game in one paragraph

Lucid is a top-down action roguelike for phones and Steam, played in landscape.

- You are **the Sleeper**, who can't wake up, fighting through surreal dreams.
- You move and dash yourself, but you never attack directly. Combat runs on the **Loop**: a strip of 4–6 cards that fire automatically, left to right, on a pulse.
- The player's skill is **reordering the Loop**: drag a card while time slows to 10%, which drains Lucidity.
- Neighboring pairs either fuse into a **Dreamform** (12 of them) or misfire into a **dud** (10 of them).
- Cards can be **inverted** by enemies or by other cards.
- The roadmap is in `GAME_PLAN.md`:
  1. Feel test (done).
  2. **First dream layer (current)**.
  3. Sanctuary hub with allies.
  4. Full dream: 3 layers, real art.
  5. Public demo.

## 2. Where we left off

### Phase 2 build order (decided Dec 2, in `CLAUDE.md`)

1. Placeholder art plus the five Phase 2 enemies: **done in session 4** (tag `playtest-004`).
2. Rooms, doors, room rewards, small Baku and the three Pursuit hazards: **not started**. This is the next session.
3. **Phobetor**, the realm boss in room 6: **built in session 5**, before step 2, at Daniel's request.
4. Full-run iPhone test. **Gate:** losing to Phobetor makes Daniel want one more run.

### Session 5 (Dec 2): what was asked and what got built

Daniel asked for the following. Everything listed is built, and the suite passes (152 tests).

- **Phobetor** (`sim/phobetor.gd`):
  - One body at 2× the Sleeper's size.
  - Three attacks, each **tell (anticipation, ground marker shown first) → act → rest (recovery)**:
    - **lunge**: a long narrow wedge, then a fast straight rush. Benches and lampposts stop it and stagger him.
    - **pounce**: a circle at the landing spot, then a leap. He can't be targeted while airborne.
    - **sweep**: a wide arc in front. It punishes standing still.
  - **At 50% HP** he quickens and **chains two attacks with a 0.6 s gap** (no marker, no damage) between them.
  - **Recovery takes ×1.5 damage**; it's the window to land Casts.
  - **Reduced crowd control:**
    - Statuses decay 2.5× faster on him.
    - Heavyfoot slows him to 60% (other enemies 30%) and chill to 75% (others 50%).
    - Control during a tell knocks him into a 0.6 s recovery.
    - Then comes a **3 s "steadfast" guard** with its own shield glyph. Further holds slide off and pop "Phobetor shrugs it off".
  - **No slowing zones. He never touches the Loop:** `sim/phobetor.gd` doesn't reference it, and a test checks this.
- **Markers** (`WorldView.draw_boss_marker`, static, reused by the bible page). None relies on red alone:
  - the wedge has chevrons and a fill that grows toward impact;
  - the circle has a pulsing bright ring, a growing fill and ticks;
  - the arc has a bright leading edge and slash marks.
- **Run structure** (`design/realms.json`, `sim/realm_db.gd`):
  - 5 combat rooms (tiers 1–5, one wave each), then the boss room 6.
  - Between rooms comes a reward pick (a card into a Loop slot on even rooms, into the Pocket on odd rooms).
  - Beating Phobetor ends the run on **"Realm cleared"**.
  - **The run log** (`game/run_log.gd`, `user://run_log.json`, the last 50 runs) records run time, per-room time, hits taken, the room you died in and deaths per room. It also prints `[run] {json}` to the console. The end screens show it.
- **Pursuit placeholder art** (`game/art/env_art.gd`, all code-drawn behind a painter registry, so final art can replace it):
  - mid-value slate floor tiles **A01–A04** (inside, edge, corner, south row), low noise, with a square kawung inlay;
  - walls **B01–B04** (door, windows, arcade, gate). Sides facing the camera become low rails, so walls never hide play.
  - the island drop below the floor;
  - **props with real collision**: bench, lamppost, flower box, notice board. They're depth-sorted by their feet and fade to 35% when they overlap the Sleeper.
  - dim decorative lamp pools;
  - a low-contrast **dream-logic backdrop** (repeating corridor, unending staircase, repeating street) with parallax.
- **Arena** (`sim/arena.gd`, template `pursuit_square` in `realms.json`):
  - one small walled square, 720×440 ground units, tile 40, start point near the south edge;
  - spawn points in the doors, arches and gate. Phobetor enters through the B04 gate.
- **Debug grayscale toggle:** the G key, or "Grayscale check" on the title and end screens. It's saved in settings and is a full-screen shader layer.
- **Visual-bible page** (title → "Visual bible"): two new sections.
  - **"Pursuit arena"**: the arena in the saved camera mode, every character on the floor, and Phobetor's three markers animating.
  - **"Phobetor, the Pursuer"**: scale against the Sleeper and 3 attacks × anticipation, attack and recovery poses.
  - Both work with the page's Grayscale and Silhouette toggles.
- **HUD:** room label ("Room N / 6" or "Phobetor"), run timer, and a boss bar with a 50% notch ("· quickened" in phase 2).
- **Tests:** `test/sim/test_phobetor.gd`:
  - each telegraph shows before damage, and each attack can be dodged during its tell;
  - recovery windows of at least 0.75 s, in phase 2 too;
  - phase 2 at 50% and the chain gap;
  - reduced crowd control versus a Mare;
  - the Loop's order, flips and silence are unchanged over a fight;
  - room 6 is the boss, and clearing it ends with "cleared";
  - death records the room.

Also done this session: the `design/decisions-from-chat.md` entries were merged into `CLAUDE.md` and marked merged.

### Not done yet (from the session 5 request; do these first)

1. **More GUT tests that were planned but not written:**
   - env art: floor luminance against `sleeper_trousers` and `enemy_body` (a difference above 0.1), and against void and backdrop;
   - decorative lamp effective luminance below `TELL_EDGE`, `sleeper_shirt` and `sleeper_thread`;
   - backdrop contrast stays low;
   - every env painter draws;
   - prop collision and `Arena.push_out`;
   - `RunLog` record and load with a temp path (`RunLog.path` is a static var for this);
   - room flow and stats in more depth.
   - Also update `test_art`: Phobetor at 2.0 relative scale; `test_attack_markers_do_not_rely_on_red_alone` should also cover the `"phobetor"` telegraph branch; the steadfast glyph should be distinct.
2. **Look at it in the browser:** run `.\godot.ps1 export-web`, then `.\godot.ps1 serve`, and open `http://127.0.0.1:8060/`. Check the arena in all 3 camera modes, the bible sections and the fight. **Nothing in session 5 has been eyeballed in a browser yet.**
3. **Add "as built" notes to `CLAUDE.md`** for Phobetor, the arena and env layer, the run log and the grayscale toggle, and extend its code-layout list with `sim/arena.gd`, `sim/realm_db.gd`, `sim/phobetor.gd`, `game/art/env_art.gd` and `game/run_log.gd`. Section 2 here has the facts.
4. Tag **`playtest-005`** once Daniel has a build to play, and give him the Pages link and a 3–5 line changelog.

### Choices made in session 5 that Daniel hasn't confirmed (ask him)

- The arena is 720×440 ground units: fixed, decoupled from the screen, and framed by the camera.
- Each combat room is **one wave**: tier N means wave N.
- Phobetor has 460 HP. This hasn't been balance-tested; watch the run log.
- He **can't be hit mid-leap**.
- **Props block walking, the Mare's charge, Phobetor's lunge (with an extra 0.45 s stagger) and enemy shots, but never the player's Casts.**
- The floor inlay is a square kawung motif, not a rosette ring, so it can't be mistaken for an attack marker.
- **A run is one realm for now:** `run.realms` in `realms.json` is `["pursuit"]`. The decided structure, two pool realms plus the Red King, needs more realms.
- After control wears off he is "steadfast" for 3 s.

### Next session: the rooms session (Phase 2, step 2)

Build these from `CLAUDE.md` § Environments and § Cast:

- doors between rooms;
- room rewards;
- **small Baku**, who eats one hazard per encounter or removes one negative slot modifier;
- the three Pursuit hazards:
  - **Falling Memory**: a marked zone;
  - **Unstable Floor**: cracks, then erupts;
  - **Chasing Shadow**: a sweeping band.
- Every hazard is telegraphed and uses the bright-edge-plus-shape marker rule.
- After that comes the full-run iPhone test.

## 3. Known bugs and risks

- **Fixed at handover:**
  - Phobetor's mane and cloak polygons folded over themselves in crouched poses, so triangulation failed. `Art._poly_fold` now falls back to the convex hull.
  - The bible arena got a negative zoom before its first layout. It's now clamped.
- **The camera mode is still undecided:** top-down, ¾ iso or ¾ straight. Daniel compares them with the View button, V or pad Y. Claude recommends ¾ straight. The default saved mode is `top`.
- **Readability on the phone** (a lot of status markers) still needs checking in iPhone Safari.
- **Cards that can still do nothing** (no fallback yet; Daniel's call): normal Frost, Heavyfoot, inverted Wrongway, inverted Freefall with nobody in range.
- **The Phaser build** in `src/` (plus `package.json`, `vite.config.ts`, `index.html`, `dist/`, `node_modules/`) is legacy and frozen. Move it to `legacy/phaser/` or delete it only once Daniel confirms the Godot build on the iPhone. `node`/`npx` is still used by `.\godot.ps1 serve` (vite).
- **`project.godot` was re-saved by the editor** in session 5, which dropped a few lines that only restated defaults (`orientation=0`, `keep_screen_on=true`, `emulate_mouse_from_touch=true`, `config/icon=""`) and the header comment. No behavior changed.
- **The web build must stay single-threaded** (no special server headers on GitHub Pages) and light enough for Safari. The HUD shows FPS at the top left for checking this.

## 4. Godot specifics

### Version, renderer, display

- **Godot 4.7.2-stable, standard (not .NET).** It's portable, in `D:\claude\tools\godot-4.7.2` (self-contained mode, with export templates in `editor_data\`).
  - CI downloads the same version (`GODOT_VERSION` in `.github/workflows/playtest.yml`).
  - **Don't upgrade.**
- **Renderer:** `gl_compatibility` on desktop and mobile. Feature tags: `4.7`, `GL Compatibility`.
- **Viewport:** 844×390 base (iPhone landscape), stretch mode `canvas_items`, aspect `expand`.
- **Clear color:** `#14102a`. The theme font is `res://assets/fonts/Quicksand.ttf` (OFL licence in `assets/fonts/OFL.txt`).
- **Main scene:** `res://game/main.tscn`.

### Scene hierarchy and nodes

There is **one scene file**. `game/main.tscn` is a single `Node2D` named "Main" running `game/main.gd`. Everything else is built in code in `main._ready()`:

```
Main (Node2D, main.gd)
├── WorldView (Node2D, world_view.gd)     # ground pass, then depth-sorted upright pass, telegraphs, pops
├── Hud (Node2D, hud.gd)                  # hearts, Lucidity, room label, timer, boss bar, Loop strip, Pocket, DASH, View pill
├── Overlay (CanvasLayer layer 10, ui/overlay.gd)   # title / reward / game over / realm cleared / portrait prompt menus
│    └── Control root → panel of Labels, Buttons and PickCard controls (ui/pick_card.gd)
├── BiblePage (CanvasLayer layer 20, bible/bible_page.gd)  # visual-bible page: ScrollContainer of Section controls
└── gray layer (CanvasLayer layer 15) → ColorRect with the grayscale ShaderMaterial (BiblePage.GRAY_SHADER)
```

- **No physics nodes, no Camera2D, no TileMap, no AnimationPlayer.** All drawing is immediate-mode `_draw()`.
- The camera is the `ViewProjection` transform (see Camera, below).

### Autoloads and singletons

- **No autoloads.**
- Global helpers are `class_name` scripts with static functions or static caches:
  - `Settings` (`user://settings.cfg`);
  - `Bindings` (loads `bindings.json` into the InputMap);
  - `ArtPalette` (color roles from `palette.tres`) and `Palette` (UI colors);
  - `CardDb.get_default()` (`cards.json`) and `RealmDb.get_default()` (`realms.json`), both cached;
  - `RunLog` and `Art`;
  - `EnvArt`, `Glyphs` and `CardIcons` (painter registries).

### Signals, events, resources

- **Signals:**
  - `InputRouter.device_changed(device)` and `InputRouter.view_toggled`;
  - `Overlay.action(a: String)` for button actions: `start` (also used by "Dream again"), `view`, `bible`, `gray`, and `pick:<card>`;
  - `BiblePage.closed` and `PickCard.pressed`.
- **Game events are plain dictionaries, not signals:**
  - `LoopEngine.tick(dt)` returns events (card fires, Dreamforms, duds, cycle) that `World.handle()` applies through `Effects` registries keyed by card id;
  - `World.ui_events` (pulse, fire, dud) feed HUD animation;
  - `World.pops`, `rings` and `parts` are visual queues.
- **Resource classes:** `ArtPalette` (extends `Resource`, data in `design/art/palette.tres`: swatches with sources plus role names). Everything else is `RefCounted`.

### Gameplay loop and systems (sim side, all headless-testable)

- `main._process`:
  - takes the real frame time, capped at 50 ms;
  - calls `world.update(rdt, move)`, where move is the screen stick turned into a ground direction by the camera;
  - updates the camera, syncs the overlay and redraws;
  - in portrait it pauses and shows the rotate prompt.
- **`World` phases:** `title` → `play` ⇄ `reward` → `over` | `cleared`.
  - `start()` builds the rooms from `realms.json` and calls `start_room()`.
  - An empty room triggers `room_cleared()` after 1.1 s, or 2.2 s after the boss: a reward, or "cleared" after the last room.
- **The order of `World.update`:**
  1. Slow motion and Lucidity.
  2. The timed `queue` and the spawn queue.
  3. `loop.tick` → `handle`.
  4. The player: move, dash or lurch, Hag circle slow, props push out.
  5. Enemies: crowd-control decay, a per-type AI state machine (`move → tell → act → rest`), props, contact.
  6. Projectiles, pianos, rings, particles.
  7. The room-cleared check.
- **Enemies:** Mare, Oneiroi, Alp, Old Hag (plus its knot), Makura-gaeshi and Phobetor. Behavior and tunings are in the `World.FOE`, `World.TYPES` and `Phobetor.*` constants; `CLAUDE.md` § "As built (session 4)" describes them.
- **Player tuning** (`World.TUNING`):
  - movement 175, dash 620 for 0.18 s, dash cooldown 1.5 s;
  - 5 hearts, 0.9 s of invulnerability after a hit;
  - slow motion at 10% speed;
  - Lucidity drains 35/s and refills 4/s.
- **Collision is pure math in `sim/`:**
  - circles for actors, with distance checks;
  - Phobetor's wedge, circle and arc tests;
  - `Arena.push_out` for props, as circles (lampposts) or rects;
  - clamping to the arena (`World.clamp_x/clamp_y`).
- **There are no Godot collision layers or masks.**
- **RNG:** `SeededRng`, so a seed replays a run (tested).

### Input mappings

- **Every binding is in `game/input/bindings.json`**, loaded into the InputMap by `Bindings.apply()` at startup:
  - move: WASD, arrows or the left stick (deadzone 0.25);
  - dash: Space, Shift or pad A;
  - slow time: Q, right mouse or the left trigger (threshold 0.5);
  - Loop slots: keys 1–8; Pocket: Z, X, C;
  - cursor: the D-pad;
  - confirm: Enter or A; back: Escape or B;
  - toggle_view: V or pad Y; toggle_gray: G.
- Menus also use Godot's `ui_*` actions.
- **Touch:** a floating joystick on the left half; tap the right half or DASH to dash; hold and drag a card to slow time and reorder. Hit-testing is in `game/ui_layout.gd`.
- `InputRouter` maps devices to actions and switches hints automatically (touch, kbm or pad). `LoopControl` handles picking up, dropping and swapping cards, and slow time.
- `test/game/test_input.gd` checks that the same swap gives the same Loop order from every device.

### Camera and coordinates

- **Ground units:** x to the right, y "down" (toward the camera). The origin is the arena's top-left (far-left) corner.
- `World.W` × `World.FL` is the arena (720×440 in a run; tests use an open `resize(800, 400)` arena with no walls or props).
- Height (`h`) is separate and goes up the screen by `view.hs` pixels per unit.
- **`ViewProjection`** (`game/view/view_projection.gd`) has three orthographic modes:
  - `top` (ground = screen);
  - `iso` (40° pitch, 45° yaw);
  - `three_quarter` (40° pitch, no yaw).
- `ground(p)`, `point(p, h)`, `to_ground(screen)`, `ground_xform()` (for drawing ground shapes) and `screen_dir_to_ground(v)` (for input).
- `update_camera` centers each axis that fits and follows the Sleeper on an axis that doesn't, never showing past the edge.
- Collision and speeds are identical in every mode; only drawing changes.
- The mode is saved in `Settings` (`view/mode`). `zoom` is 1 in play; the bible page uses less.

### Addons, plugins, MCP

- **Addon:** GUT (Godot Unit Test) in `addons/gut/`, enabled as an editor plugin. Its config is `.gutconfig.json` (dirs `res://test/`, prefix `test_`, subdirectories included). It's excluded from the web export.
- **MCP:** the project has no MCP configuration (no `.mcp.json`). Claude Code ran in the Claude desktop app and used its own tools; none of them are needed to build, test or export.
- **CI:** `.github/workflows/playtest.yml`. It runs GUT on every push and pull request, and on `main` it exports the web build and deploys it to GitHub Pages.

### Assets and import conventions

- **Runtime assets are tiny:** the Quicksand font, plus JSON data (`design/cards.json`, `design/realms.json`, `game/input/bindings.json`). They're pulled into the export by `include_filter`.
- **All character, enemy and environment art is code-drawn placeholder art** behind swappable layers:
  - `Art` (characters, with `ANIMS` per kind and `HEIGHT` scales; Sleeper = 40 px, Phobetor = 80);
  - `EnvArt` (tiles, walls, props, backdrop);
  - `CardIcons` and `Glyphs`.
- To swap in sprite sheets later, register a painter per kind that draws a texture. Game code doesn't change.
- **Concept PNGs in `design/art/`** (`*-ai.png`, readability tests, value check) are references only.
  - **They are untracked in git on purpose** (AI art must never ship; Steam disclosure rules).
  - The web export excludes `design/art/*.png`.
  - Godot imports them with default texture settings (`.import` files, also untracked).
- **Colors:** add a swatch (with its source) and a role to `palette.tres`, then use `ArtPalette.c("role", alpha)`.
- **Line endings:** LF.

### Launch, test, export

Use Windows PowerShell 5.1, from `D:\claude\LUCID_ROGUELIKE_GAME\lucid-starter\lucid`:

```powershell
.\godot.ps1 editor
```

```powershell
.\godot.ps1 run
```

```powershell
.\godot.ps1 test
```

```powershell
.\godot.ps1 export-web
```

```powershell
.\godot.ps1 serve
```

- `test` runs a headless import, then GUT. Exit 0 means pass. It also fails if any `SCRIPT ERROR` or `Parse Error` appears, because GUT would otherwise skip a broken test file silently. GUT counts engine errors during a test (for example "Invalid polygon data") as failures.
- `export-web` builds the single-threaded web build into `build\web`.
- `serve` serves it on port 8060 for a phone on the same Wi-Fi (vite via portable node).
- **For git**, run this first:

  ```powershell
  $env:PATH="D:\claude\tools\node-v26.14.0-win-x64;D:\claude\tools\mingit\cmd;$env:PATH"
  ```

- **Playtest link:** https://danchandrr.github.io/LUCID/. It redeploys on every push to `main` after CI passes. Tags `playtest-001` to `playtest-004` exist.
- **Saved data:**
  - `user://settings.cfg`: camera mode and the gray toggle;
  - `user://run_log.json`: the run log.
  - On the web, both live in the browser's IndexedDB.

## 5. Context from the planning chats not written elsewhere

- **Workflow:**
  - Daniel plans in claude.ai. Decisions from there are appended to `design/decisions-from-chat.md`, and the coding agent merges them into `CLAUDE.md` at the start of each session.
  - Daniel pastes a session brief, and the session ends with a pushed build, the Pages link and a short changelog.
- **Daniel's own test of success** for Phase 2 is emotional: *losing to Phobetor should make him want one more run*. Balance toward tense but fair. Every hit should feel avoidable because the marker was clear.
- **Art pipeline later:**
  - Daniel will hire an artist after the Phase 2 gate.
  - The style test is the Sleeper (concept, model, 4 animations) plus one painted room.
  - Keep every visual behind the painter registries so the art drops in.
- **Allies' dialogue and story text:** Daniel writes them. Don't write lore or dialogue; keep placeholder text minimal.
- **Out of scope until asked:**
  - other realms and bestiary entries (Tindihan is proposed, not approved);
  - the Sanctuary hub (Phase 3);
  - Steam and GodotSteam, TestFlight and Android builds;
  - a remapping screen (needed before Steam).
