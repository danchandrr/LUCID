## NOW
Holder: none
Since: 2026-12-03 12:11
Task: Author actual Pursuit floor outlines and matching collision.
Done: Six seeded outlines, matching walls, flat stair treads, room names in the run log, and shape-weighted enemy picks after the two teaching waves. Room six uses the fixed Phobetor courtyard.
Camera: Kept the existing bounded follow. An axis that fits stays centered; longer axes scroll at normal gameplay scale. Checked a 667 × 375 landscape viewport above the Loop strip in all three projections.
Next step: Play a Pursuit on iPhone Safari. Check the inside corner of the bend and the ring's inner wall while dashing; include the run seed and room number in feedback.
Pushed: playtest-022 at 1f4abcd on main. All 219 local GUT tests passed, including 48 layouts per template and delayed wave spawns across 24 runs.
Unverified: Physical iPhone Safari.

# Latest handover · playtest-022

Choose **Fall asleep**. The first five rooms draw five distinct plans from six: corridor, bent passage, stair landing, crossroads, courtyard circuit and rectangular hall. The seed varies the dimensions, orientation, furnishing and spawn sequence. After the two teaching waves, corridors favour Mare and bends favour Alp. Each finished run records the template name for every room reached.

## Previous build · playtest-021

Choose **Fall asleep** or enter from the Sanctuary. The first four fights draw each layout once in seed order. Room five starts a new draw. Low stonework marks the corridor, switchback landing, street junction and arcade hall. Enemies arrive at least four tiles from the Sleeper, including late arrivals and the Oneiroi flock. The original courtyard hosts Phobetor. Report the **Run seed** and room number from the result screen to reproduce the layout.

## Previous build · playtest-020

From a normal result, choose **Return to Sanctuary**. Walk to Big Baku under the joglo roof and choose **Stand up** after resting. Reopening the game here starts at the pavilion approach. Walk to **Exit** and choose **Enter the dream** for room 1 with fresh hearts, Loop and Pocket. The checkpoint saves the location only. Daniel retains ally dialogue.

## Previous build · playtest-019

Choose **Fall asleep** for the full Pursuit with the five practice wind-ups. The reins and raised palm signal direction, the Hag marks her distant circle, and the pillow marks its Loop slot. Oneiroi shows the Cast it actually copied. Incoming hits flash the attacker while its wind-up pose continues.

## Previous build · playtest-018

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
