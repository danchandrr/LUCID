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
