## NOW
Holder: codex
Since: 2026-12-03
Task: Five-enemy Pursuit dodge practice
Done: enemy picker, individual wind-ups, opening Lamp Cast, repeatable pillow flips, entry/retry and signature tests.
Next step: Try all five tells on iPhone Safari, including in grayscale. The full Pursuit and Phobetor replay test is still pending.
Pushed: no. Green local commit ce55799. Push to origin/main needs explicit approval. Tag playtest-018 after pushing.
Unverified or broken: practice readability and touch feel on a physical iPhone
Files touched: sim/world.gd, game/main.gd, game/hud.gd, game/world_view.gd, game/art/art.gd, test/game/test_menus.gd, HANDOVER.md

# Latest handover · local candidate for playtest-018

Open **Dodge practice** and choose a foe. Mare tightens its reins, Alp raises its palm, Oneiroi folds its wings around a copy of your opening Lamp, Old Hag plants her spindle to stitch a circle where you stood, and Makura-gaeshi hoists its spinning pillow. Watch the stitched circle for the Hag's landing site and the Loop strip for the pillow's target. Makura practice cycles Mirror Step so a marked slot can fire inverted and become eligible again. Open Menu to retry or switch opponents at any time.

## Previous build · playtest-017

Choose **Dodge practice · Mare** on the title screen. One Mare charges repeatedly while automatic Casts are paused. Its outline pulses crimson with a pale rim and its reins point toward the committed charge. The standard Pursuit still uses the lane marker. Retry after losing all hearts, or leave through Menu. Practice attempts stay out of the run log.

## Previous build · playtest-015

Build playtest-014 added the Pursuit's three hazards and small Baku. Build playtest-015 applies Daniel's notes on it.

- **Hazards:** Falling Memory (from room 2), Unstable Floor (from room 3) and Chasing Shadow (rooms 4–5). They're marked first, can be stepped out of or dashed through, and hurt enemies caught in them, except the band.
- **Hazards speed up when you stall:** after 15 s in a room, they come more and more often, reaching 2.5× as often at 60 s.
- **Phobetor's fight has hazards too:** one at a time, about every 9–13 s, speeding up the same way.
- **Slot door:** +1 Loop slot filled from your own Pocket. No new card, so Card and Slot are a real trade-off.
- **Small Baku** eats one thing per room: a hazard about to hit you, or a pillow's flip mark.

Next: a full iPhone Safari run.

[Earlier sessions and tuning](design/decisions-log.md) · [Binding rules and open questions](CLAUDE.md) · [Build and test commands](design/tech-notes.md)
