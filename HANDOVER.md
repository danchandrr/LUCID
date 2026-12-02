## NOW
Holder: none
Since: 2026-12-03
Task: Mare dodge practice for the iPhone telegraph playtest
Done: title entry, single-Mare encounter, pulsing outline, directional reins, retry and run-log isolation
Daniel liked the Mare tell on iPhone and requested a thinner outline. Playtest-017 reduces the crimson radius and keeps the pale rim. Next step: Daniel tries Dodge practice · Mare on iPhone Safari and reports whether the rider's wind-up gives enough warning to dodge. The full Pursuit run and Phobetor replay gate are still pending.
Pushed: see the playtest-017 tag
Unverified or broken: iPhone readability, touch feel and grayscale still need Daniel's check
Files touched: sim/world.gd, game/main.gd, game/hud.gd, game/world_view.gd, game/art/art.gd, test/game/test_menus.gd, HANDOVER.md

# Latest handover · playtest-017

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
