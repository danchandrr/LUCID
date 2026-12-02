# AGENTS.md: Lucid (for Codex and other coding agents)

Read these first, in order:

1. **`HANDOVER.md`**: where development stopped, what is built, known issues, the next tasks, and the Godot specifics (scenes, input, camera, launching, testing and exporting).
2. **`CLAUDE.md`**: the project's standing instructions and every design decision made so far. **Treat it as binding, exactly like this file.** It was written for Claude Code, but its rules apply to any agent.
3. `GAME_PLAN.md` (vision and roadmap), `design/cards.json` (card data, source of truth), `design/art/visual-bible-v1.md` and `design/art/character-sheets-v1.md` (art direction), `design/lore/dream-bestiary-v1.md` (cast and guardrails).

## Hard rules

- **Engine:** Godot **4.7.2-stable, standard build (not .NET), GDScript only, GL Compatibility renderer.** Do not upgrade Godot, switch renderers or migrate the project.
- **Project root:** `D:\claude\LUCID_ROGUELIKE_GAME\lucid-starter\lucid` (it is also the git repo). The remote is `https://github.com/danchandrr/LUCID.git`, branch `main`.
- **Layout:**
  - `loop/` (Loop engine) and `sim/` (arena simulation) are pure `RefCounted` code with no scenes or Nodes, so they can be tested headless.
  - `game/` holds rendering, input and UI only.
  - Tests in `test/` mirror these folders.
- **Content is data:**
  - Cards live in `design/cards.json` and realms, rooms and arenas in `design/realms.json`.
  - Input bindings live in `game/input/bindings.json` and colors in `design/art/palette.tres`.
  - Adding content should not require engine edits.
- **Colors:** use `ArtPalette.c("role")`. A test bans raw color literals in `game/` and `sim/`, except on lines marked `# palette-exempt`.
- **Crimson ("threat") is only for attacks and hazards,** and only while telegraphed. **Every attack marker needs a bright edge plus a shape cue**, never red alone. Tests check both.
- **Bestiary guardrails:**
  - Telegraph every attack and every Loop disruption.
  - **Never shuffle or reorder the Loop.**
  - Never deal unavoidable damage.
  - No zone may slow the player in Phobetor's fight.
- **Don't change a card's design or a combat rule without asking Daniel**, the designer. Tuning numbers is fine; list what you changed.
- **Never commit or ship AI-generated concept art.** The `design/art/*-ai.png` and readability-test PNGs stay untracked on purpose; they are references only. Steam requires disclosing AI art.
- **Line endings are LF** (`.gitattributes`). Don't write CRLF files.
- Keep a **playable build** on `main`. Every push to `main` runs the tests in CI and deploys the web build to GitHub Pages.

## Commands (Windows PowerShell 5.1, from the project root)

```powershell
.\godot.ps1 test          # import + all GUT tests headless; exit 0 = pass (also fails on script parse errors)
.\godot.ps1 run           # run the game
.\godot.ps1 editor        # open the Godot editor
.\godot.ps1 export-web    # single-threaded web build into build\web
.\godot.ps1 serve         # serve build\web on port 8060 (phone on the same Wi-Fi)
```

- Godot, Node and git are **portable** installs in `D:\claude\tools` and are not on PATH. Before running git, prefix PATH:

  ```powershell
  $env:PATH="D:\claude\tools\node-v26.14.0-win-x64;D:\claude\tools\mingit\cmd;$env:PATH"
  ```

- Run `.\godot.ps1 test` before every commit. Add GUT tests for every new card, rule, enemy behavior and input action.

## Working with Daniel

- Daniel is a doctor who playtests on an **iPhone in Safari**, in short, irregular sessions.
- End each session with a pushed, playable build, the Pages link (https://danchandrr.github.io/LUCID/) and a **3–5 line changelog**.
- Tag builds that Daniel playtests: `playtest-NNN`, next is `playtest-005`.
- Daniel wants honest, direct feedback. When a creative decision is open, offer 2–4 concrete options and say which you'd pick.
- **At the start of each session,** merge any unmerged entries from `design/decisions-from-chat.md` into `CLAUDE.md`, then mark them merged. Don't otherwise edit that file.
