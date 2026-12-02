## NOW
Holder: none
Since: 2026-12-02
Task: Phase 2 rooms session (CLAUDE.md, "Current phase"): done. Doors, rewards, small Baku and the three Pursuit hazards are built; Daniel's playtest-014 notes are applied
Done: playtest-014 hazards and small Baku; playtest-015 speeds hazards up the longer a room goes uncleared, adds hazards to Phobetor's fight, and makes the Slot door give no new card
Next step: Daniel plays a full run on iPhone Safari (the gate: losing to Phobetor makes him want one more run). Then fix whatever that playtest turns up
Pushed: yes
Unverified or broken: checked by windowed captures at 1280x720; iPhone touch, phone screen sizes and grayscale unchecked. Boss fight plus hazards isn't balance-tested by a human yet
Files touched: sim/dream_hazards.gd, sim/world.gd, design/realms.json, game/main.gd (Slot reward text), test/sim/test_hazards.gd, test/sim/test_doors.gd, CLAUDE.md, design/decisions-log.md
Suggestions for Daniel: confirm the door tuning (Card 5 / Slot 2 / Rest 3 weights; Rest heals 2 hearts) and the hazard ramp and boss hazard pace (log, "Pursuit hazards and small Baku")

# Latest handover · playtest-015

Build playtest-014 added the Pursuit's three hazards and small Baku. Build playtest-015 applies Daniel's notes on it.

- **Hazards:** Falling Memory (from room 2), Unstable Floor (from room 3) and Chasing Shadow (rooms 4–5). They're marked first, can be stepped out of or dashed through, and hurt enemies caught in them, except the band.
- **Hazards speed up when you stall:** after 15 s in a room, they come more and more often, reaching 2.5× as often at 60 s.
- **Phobetor's fight has hazards too:** one at a time, about every 9–13 s, speeding up the same way.
- **Slot door:** +1 Loop slot filled from your own Pocket. No new card, so Card and Slot are a real trade-off.
- **Small Baku** eats one thing per room: a hazard about to hit you, or a pillow's flip mark.

Next: a full iPhone Safari run.

[Earlier sessions and tuning](design/decisions-log.md) · [Binding rules and open questions](CLAUDE.md) · [Build and test commands](design/tech-notes.md)
