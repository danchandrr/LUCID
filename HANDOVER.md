## NOW
Holder: claude
Since: 2026-12-02 21:30
Task: Phase 2 rooms session (CLAUDE.md, "Current phase"): small Baku and the three Pursuit hazards
Done: sim for all three hazards (sim/dream_hazards.gd; rooms list them in realms.json) and small Baku (sim/small_baku.gd: one bite per room, a hazard that would hit or a pillow flip mark), tests green (test_hazards.gd, test_baku.gd)
Next step: draw the hazards (ground pass telegraphs) and Baku (Art "baku" painter already exists) in game/world_view.gd, then headless capture, push, tag playtest-014
Pushed: no, 1 local wip commit
Unverified or broken: nothing drawn yet, so hazards are invisible in the game build: don't push before drawing
Files touched: sim/dream_hazards.gd, sim/small_baku.gd, sim/world.gd, sim/realm_db.gd, loop/loop_engine.gd (clear_flip), design/realms.json, test/sim/test_hazards.gd, test/sim/test_baku.gd, test/sim/test_roster.gd, test/game/test_flip_preview.gd
Suggestions for Daniel: confirm door tuning (Card 5 / Slot 2 / Rest 3 weights; Rest heals 2 hearts)

# Latest handover · playtest-013

Build playtest-012 added walk-in room doors. Build playtest-013 fixes how they display in ¾ iso.

- A cleared room opens two doors near the north wall. Walk onto a door's lit threshold to take it. Each door shows a diamond glyph and a label: **Card** (pick 1 of 3 into the Pocket), **Slot** (rarer: the pick becomes a new Loop slot) or **Rest** (heal 2 hearts).
- Only useful doors appear. Rest appears only if you've lost a heart, and Slot only if the Loop has room. These replace the old odd/even reward rule.
- The run clock stops and the Loop rests while the doors are open.

Next: small Baku and the three Pursuit hazards, then a full iPhone Safari run.

[Earlier sessions and tuning](design/decisions-log.md) · [Binding rules and open questions](CLAUDE.md) · [Build and test commands](design/tech-notes.md)
