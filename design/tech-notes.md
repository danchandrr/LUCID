# Lucid technical notes

Use Godot 4.7.2-stable standard, GDScript and GL Compatibility. Keep this version and renderer. Repository: https://github.com/danchandrr/LUCID.git on `main`. Paths below are relative to the project root unless absolute.

## Local development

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
  - `game/`: scenes only. `main.gd` steps the world; `world_view.gd` (ground pass, then depth-sorted upright pass; enemy telegraphs) and `hud.gd` draw; `ui/` holds the menus and `ui/card_tile.gd` (one card tile for the HUD and the bible page); `ui_layout.gd` is shared by drawing and hit-testing; `settings.gd` saves options to `user://`.
  - `game/art/`: `art.gd` is the sprite/animation layer (code-drawn painters today, swappable for sprite sheets per kind); `card_icons.gd` (icon grammar), `glyphs.gd` (status markers), `art_palette.gd` (color roles from `design/art/palette.tres`; code calls `ArtPalette.c("role")`, and a test bans raw color literals in `game/` and `sim/`).
  - `game/view/view_projection.gd`: the camera modes. `game/bible/`: the visual-bible page (`bible_page.gd`) and the roster text (`roster.gd`).
  - `game/input/`: the one input layer. `bindings.json` (every binding), `bindings.gd` (loads it into InputMap), `input_router.gd` (devices to actions, tracks the last device), `loop_control.gd` (pick up, drop, swap, slow time).
  - `test/`: GUT tests mirroring `loop/`, `sim/` and `game/`.
  - `sim/realm_db.gd` loads run and room definitions. `sim/arena.gd` owns footprints, spawn gaps and collision. `sim/phobetor.gd` owns the boss state machine and attack geometry.
  - `sim/dream_hazards.gd` holds the realm hazards (`World.perils`), scheduled per room from `realms.json`. `sim/small_baku.gd` is the companion. `World.peril_strikes` decides between a dash, Baku's bite and a lost heart.
  - `game/art/env_art.gd` draws tiles, walls, props and backdrop through a painter registry. `game/run_log.gd` stores finished-run summaries.


- Keep the code layout split three ways: `res://loop/` (Loop engine, pure), `res://sim/` (arena simulation: player, enemies, waves, effects; pure, seeded, headless-testable) and the scenes (rendering, input and UI only).

## Godot reference

The following describes the session 5 implementation. See [later playtest changes](decisions-log.md#session-5-as-built) for subsequent updates.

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
