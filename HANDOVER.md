## NOW
Holder: claude
Since: 2026-12-02
Task: Room doors and reward flow, small Baku, Pursuit hazards (CLAUDE.md, "Current phase")
Done: protocol adopted and pushed (15fcaa5). Daniel chose walk-in doors (2 on the north wall) offering Card / Slot / Rest. Sim built and tested: World.open_exits/exit_at/take_exit, arena "exits" in realms.json, test/sim/test_doors.gd (179 tests green)
Next step: draw the doors in game/world_view.gd (door frame on the north wall + diamond icon + label, per binding rules), then check in the browser, record the decision in design/decisions-log.md, push, tag playtest-012
Pushed: no, local commits after 15fcaa5
Unverified or broken: doors are invisible in the game until world_view draws them (walking to the north wall at x 140/580 still works)
Files touched: sim/world.gd, sim/arena.gd, design/realms.json, test/sim/test_doors.gd, test/sim/test_phobetor.gd
Suggestions for Daniel: tuning to confirm: Rest heals 2 hearts; door weights Card 5 / Slot 2 / Rest 3. The odd-Pocket/even-Slot rule is replaced by doors

# Latest handover · playtest-011

Build `8848eb8` updated the Pursuit boss fight and menus.

- Playtest-011: allied ice cannot displace a committed boss attack. The pounce marker uses a landing point that fits his footprint and clears props. On the second attack of a chain, an inward dodge into reach favors sweep and an outward dodge into an open lane favors lunge. The fresh tell and safe gap still apply.
- The main menu offers normal runs, practice, the visual bible, controls and display settings. During combat, Menu (P or controller Start) pauses the run. Combat and rewards allow abandoning to the main menu. Finished runs also offer a main-menu exit.

Next: finish the room doors and reward flow, small Baku and the three Pursuit hazards. Card picks between rooms already work. Check telegraph and status readability in a full iPhone Safari run.

[Earlier sessions and tuning](design/decisions-log.md) · [Binding rules and open questions](CLAUDE.md) · [Build and test commands](design/tech-notes.md)
