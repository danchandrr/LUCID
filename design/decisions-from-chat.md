# Decisions from Daniel's planning chat

Claude (in claude.ai) appends decisions here. **Claude Code: at the start of each session, merge any new entries into CLAUDE.md, then mark them merged.** Don't edit this file otherwise.

## Dec 2, 2026: art and Phase 2 roster

*Merged into CLAUDE.md on Dec 2, 2026.*

- **Proportions:** realistic, ~6.5 heads tall, for every human or humanoid character. Not chibi; ignore the chibi sprites on the v2 Sleeper sheet.
- **Concept references** (AI-generated, for direction only; never ship them, since Steam requires disclosing AI art), all in `design/art/`:
  - `sleeper-concept-v2-ai.png`: the current Sleeper (v1 is superseded).
  - `baku-concept-v2-ai.png`: Baku, both forms (v1 is superseded).
  - `phobetor-concept-v2-ai.png`: Phobetor, **approved**.
  - `enemies-concept-v2-ai.png`: Mare, Alp, Old Hag, the Oneiroi swarm and Makura-gaeshi, **approved** as silhouette and look references. Behavior comes from CLAUDE.md, not from captions on the sheets.
  - `enemy-lineup-readability-v1.png`: all of the above at true relative game scale.
- **Phobetor:** one body with **three attack modes**, each with anticipation, attack and recovery, and a ground marker shown first:
  - **Lunge:** a long narrow wedge.
  - **Leap/pounce:** a circle at the landing spot.
  - **Claw sweep:** a wide arc in front; punishes standing still.
  The three-form version from the bestiary is postponed. Scale **2× the Sleeper** (~100 px). No zone that slows the player.
- **Mare is redesigned as the Shadow Rider:** a gaunt, hunched rider with **no horse**, straddling its own stretched shadow, steering with long braided hair-reins. ~1.1× the Sleeper. One job only: the reins snap taut (the tell), then it **charges in a straight line**. No cone (that's Alp's) and no weight effect (that's Tindihan's). In game, draw the long shadow on the ground as part of the silhouette; the braids are too small to read at 50 px.
- **Alp, the Crouching Weight:** low, wide, about 0.8× tall, with one enormous flat hand. Presses the hand down and sends a **narrow pressure cone** forward, marked first.
- **Old Hag, the Spinner:** a faceless draped figure, ~1.0×, holding an oversized spindle. Spins a **shadow circle** that slows movement until its center knot is struck.
- **Oneiroi swarm:** small pale winged masks (~0.4× each). After a visible wind-up, it **mimics a small version of the player's last Cast**. No chain explosions.
- **Makura-gaeshi:** a living pillow (~0.5×). Throws a spinning pillow; on hit it marks **one Loop slot with a flip symbol**, previewed, and that slot fires inverted once. **It never reverses movement controls.**
- **Readability notes from the lineup test:**
  - Shapes are distinct at game scale: tall pillar (Sleeper), wide trailing rider (Mare), dome with a hand (Alp), triangle with a diagonal spindle (Hag), a cluster (Oneiroi), a square (Makura), a giant (Phobetor). Keep these.
  - The dark parts of the enemies' bodies drop out on very dark floors, so keep walkable floors mid-value and add a modest rim light.
  - Mare and Phobetor share a bird-skull mask, which reads as "Phobetor's brood." Fine, as long as size keeps them apart.

## Dec 2, 2026: environments

*Merged into CLAUDE.md on Dec 2, 2026.*

- **Camera and layout reference:** `design/art/env-isometric-v1-ai.png` (left half, floating islands seen from above). The side-scroller sheets (`env-pursuit-sheet-v1-ai.png`, `env-home-sheet-v1-ai.png`) are rejected as layouts; use them only for props, motifs and doors.
- **The Pursuit realm, approved:** `design/art/env-pursuit-v2-ai.png`. Dream logic: an endless corridor, an unending staircase, a repeating street. Familiar objects (benches, lampposts, flower boxes, notice boards) on mid-value stone floors, in a small walled arena. Modular tiles A01–A04 (floor) and B01–B04 (walls and gate). Hazards: Falling Memory (a marked zone), Unstable Floor (cracks, then erupts) and Chasing Shadow (a sweeping band).
- **Crimson is reserved for attacks and hazards only.** No decorative red.
- **Value check (`design/art/pursuit-arena-value-check.png`): attack markers must NOT rely on red alone.** In grayscale the lunge wedge almost vanishes, and red-blind players will lose it too. Every marker needs a bright edge or core plus a pattern or shape cue (e.g. chevrons inside the wedge, a pulsing bright ring, a fill that grows toward impact). Add a GUT/visual test or a debug grayscale toggle to check it.
- **Decorative lamps are the brightest things on screen.** The bible reserves the strongest highlights for threats, the player and interactables, so dim the decorative lamps or make them interactable.
- **Home base, approved: the Javanese Sanctuary** (`design/art/env-sanctuary-v2-ai.png`). A central pendopo pavilion with Big Baku, side pavilions (codex/library, card altar, sleeping alcove), batik curtains, frangipani and jasmine, oil lamps, a lotus pond, an exit portal, and warm amber with lavender. No crimson.
  - **Interactive spots each get an icon in a diamond plus a label:** Codex, Cards (upgrade), Baku (rest), Exit (dream realms), Rest (sleeping alcove). Use this icon style for every interactable in the game.
  - Notes for the final art pass: make the central roof a true **joglo** (tall, steep, stacked central roof), since the current roofs read as a generic Asian pavilion. Big Baku's saddle should be blue-grey per `baku-concept-v2-ai.png`, not deep purple. No Sleeper scale check on this sheet yet.
  - **Not built in Phase 2.** It comes in Phase 3 (the Bedroom hub phase, now the Sanctuary).

## Dec 2, 2026: Phase 2 build order

*Merged into CLAUDE.md on Dec 2, 2026.*

- **Phobetor is in Phase 2,** as room 6, the Pursuit realm's finale after 5 normal rooms.
- **Build order:**
  1. Placeholder art and the five enemies.
  2. Rooms, doors, rewards and small Baku.
  3. Phobetor.
  4. Full-run iPhone test. The gate: losing to Phobetor makes Daniel want one more run.
- **Phobetor details:**
  - At 50% health he speeds up and chains two attacks, with a clear gap between them.
  - Reduced crowd control (Heavyfoot and Updraft still work, but weaker).
  - Never changes the Loop.
  - Recovery windows are the player's chance to land Casts.
  - The run ends with "Realm cleared," and logs run time and deaths per room.

## Dec 2, 2026: two coding agents (Claude Code + Codex)

*Merged into CLAUDE.md, AGENTS.md and HANDOVER.md on Dec 2, 2026.*

- Daniel now switches between **Claude Code and Codex** as coding agents, swapping when one hits its usage limit, often mid-task. Only one works at a time.
- The handoff rules are in **`AGENT_PROTOCOL.md`** (repo root). Both agents follow it. CLAUDE.md stays the single source for game rules and state.
- **When merging this entry:**
  1. Add this as the first line under the title in **CLAUDE.md** and **AGENTS.md**:
     `Read [AGENT_PROTOCOL.md](AGENT_PROTOCOL.md) first: Claude Code and Codex share this repo and hand off mid-task.`
  2. In CLAUDE.md, "Working with Daniel": change "Claude writes the code" to say that Claude Code or Codex writes the code, one at a time, per AGENT_PROTOCOL.md.
  3. Add the **NOW block** (template in AGENT_PROTOCOL.md) at the top of **HANDOVER.md**, above "Latest handover", filled in with the current state.
  4. Commit as `[<agent>] adopt AGENT_PROTOCOL for Claude Code + Codex handoffs`, run `.\godot.ps1 test`, then push.

## Dec 3, 2026 · Sanctuary decisions for Daniel

**Daniel approved U1 and S2 on Dec 3, 2026. Merged into CLAUDE.md.** The playtest-023 Workshop and Shop are walk-up previews. Choose one upgrade model and one stock model independently.

### Card upgrades

At the loom, select an owned card from the Loop or Pocket, preview the exact benefit, price and balance, then confirm. Save rank per profile and card ID. Every copy uses that rank, including a copy found later. Charge once per confirmed rank. Dreamforms, duds and practice use their existing values.

| Choice | Maximum | Cost in Dream Shards | Change per card |
| --- | --- | --- | --- |
| U1 · Single stitch (recommended) | +1 | 8 | Apply one increment from the table below. One purchase gives a noticeable change and is easy to compare in playtests. |
| U2 · Two stitches | +2 | 5 for +1, then 10 for +2 | Each rank gives half the listed increment, added to the base value. Rank +2 reaches the same ceiling as U1. |

The proposed stat applies to the normal firing unless specified. Echo and Invert stay at rank 0 and are explicitly marked ineligible at the loom. Their fixed shaping rules are part of the approved Loop design.

| Card | Full increment at maximum rank |
| --- | --- |
| Moth Swarm | +15% moth hit damage |
| Rain | +0.6 s Wet |
| Frost | +0.4 s chill |
| Lamp | +0.5 s exposure |
| Falling Piano | +15% impact damage |
| Mirror Step | +20 ground units of reflection reach |
| Echo | Ineligible. Repeat strength stays at 60%. |
| Invert | Ineligible. The next eligible card already flips completely. |
| Avalanche | +15% boulder damage |
| First Light | +0.5 s exposure on a first-slot cast |
| Updraft | +12 ground units of launch radius |
| Freefall | +12 ground units of splash radius on a successful slam |
| Milktooth | +15% tooth hazard damage |
| Spit | +15% shard damage |
| Wrongway | +15 ground units of inverted doorway selection radius |
| Hallways | +15% damage per hop |
| Heavyfoot | +18 ground units of slow radius |
| Pursuit | +0.5 s shadow lifetime |
| Footfall | +6 ground units of footprint radius |
| Catchup | +15% cooldown recovery, retaining the existing slot multiplier |

### Dream Shards and shop stock

Proposed wallet for either stock model: begin with 8 Shards to try one purchase immediately. Bank 2 per completed normal Pursuit room plus 4 for defeating Phobetor, once per finished run. Losses keep earnings for cleared rooms. Practice and abandoned runs award zero. Save the payout with its run record so reopening a result cannot pay twice.

| Choice | Card stock | Relic stock |
| --- | --- | --- |
| S1 · Fixed shelves (recommended) | Mirror Step or Milktooth, 6 Shards each. Both stay on display until bought. | Lotus Purse, 12 Shards. Grants 1 extra Shard per finished normal run that cleared at least one room. |
| S2 · Night market | Two distinct unowned cards from Mirror Step, Milktooth, First Light and Footfall, 6 Shards each. Advance stock on completion of a normal run and preserve it on reload. | Lotus Purse at 12, or Weaver’s Bobbin at 14 (1 Shard off each future upgrade, minimum price 1). Alternate the displayed relic each finished run while both are unowned. |

A card purchase permanently unlocks it for the starting deck. At the stall choose an unlocked card and one of the three starting Pocket slots to replace. The replaced card stays available to equip again. Relics are permanent, unique and take effect automatically. Both choices give Shards a use without adding enemy drops or changing room rewards.
