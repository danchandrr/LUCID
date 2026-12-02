## NOW
Holder: none
Since: 2026-12-02
Task: Phase 2 rooms session (CLAUDE.md, "Current phase"): doors and rewards done; small Baku and the three Pursuit hazards remain
Done: walk-in room doors (Card / Slot / Rest), pushed and tagged playtest-012
Next step: small Baku (eats one hazard per encounter or removes one negative slot modifier), then the Pursuit hazards: Falling Memory (marked zone), Unstable Floor (cracks, then erupts), Chasing Shadow (sweeping band). Every hazard is telegraphed with a bright edge plus shape
Pushed: yes
Unverified or broken: doors were checked in top-down only (headless capture at 1280x720); the ¾ iso and ¾ straight views and iPhone touch are unchecked
Files touched: sim/world.gd, sim/arena.gd, design/realms.json, game/world_view.gd, test/sim/test_doors.gd, test/sim/test_phobetor.gd, design/decisions-log.md
Suggestions for Daniel: confirm door tuning (Card 5 / Slot 2 / Rest 3 weights; Rest heals 2 hearts)

# Latest handover · playtest-012

Build playtest-012 adds walk-in room doors.

- A cleared room opens two doors near the north wall. Walk onto a door's lit threshold to take it. Each door shows a diamond glyph and a label: **Card** (pick 1 of 3 into the Pocket), **Slot** (rarer: the pick becomes a new Loop slot) or **Rest** (heal 2 hearts).
- Only useful doors appear. Rest appears only if you've lost a heart, and Slot only if the Loop has room. These replace the old odd/even reward rule.
- The run clock stops and the Loop rests while the doors are open.

Next: small Baku and the three Pursuit hazards, then a full iPhone Safari run.

[Earlier sessions and tuning](design/decisions-log.md) · [Binding rules and open questions](CLAUDE.md) · [Build and test commands](design/tech-notes.md)
