## NOW
Holder: none
Since: 2026-12-02
Task: Phase 2 rooms session (CLAUDE.md, "Current phase"): done. Doors, rewards, small Baku and the three Pursuit hazards are built
Done: the three Pursuit hazards (sim/dream_hazards.gd; rooms list them in realms.json) and small Baku (sim/small_baku.gd), drawn in all three camera views, playtest-014
Next step: Daniel plays a full run on iPhone Safari (the gate: losing to Phobetor makes him want one more run). Then fix whatever that playtest turns up
Pushed: yes
Unverified or broken: hazards and Baku checked by a windowed capture at 1280x720 in all three views; iPhone touch, phone screen sizes and grayscale unchecked
Files touched: sim/dream_hazards.gd, sim/small_baku.gd, sim/world.gd, sim/realm_db.gd, loop/loop_engine.gd (clear_flip), design/realms.json, game/world_view.gd, game/art/art.gd, test/sim/test_hazards.gd, test/sim/test_baku.gd, test/sim/test_roster.gd, test/game/test_flip_preview.gd, CLAUDE.md, design/decisions-log.md, design/tech-notes.md
Suggestions for Daniel: confirm the door tuning (Card 5 / Slot 2 / Rest 3 weights; Rest heals 2 hearts) and the hazard and Baku choices (log, "Pursuit hazards and small Baku")

# Latest handover · playtest-014

Build playtest-014 adds the Pursuit's three hazards and small Baku.

- **Falling Memory** (from room 2): a ring marks where you stand and a framed picture falls into it. Step out or dash.
- **Unstable Floor** (from room 3): the tiles under you crack, then erupt with stone shards.
- **Chasing Shadow** (rooms 4–5): a dark band sweeps the whole courtyard. Slip through its lit gap or dash through it.
- **Hazards also hurt enemies** caught in them, except the band, so luring enemies into them works.
- **Small Baku** follows you and eats one thing per room: a hazard that was about to hit you, or a pillow's flip mark. Its throat glows amber while it's still hungry.

Next: a full iPhone Safari run.

[Earlier sessions and tuning](design/decisions-log.md) · [Binding rules and open questions](CLAUDE.md) · [Build and test commands](design/tech-notes.md)
