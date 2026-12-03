# Lucid decisions and session history

Approved decisions remain binding. Session reports describe their build at the time. Later dated playtest notes supersede earlier tuning and completion reports. Paths in archived text are relative to the project root.

## Phase 2 build order and port history

- The feel test passed its gate. **Phase 2: the first dream layer** is next: 5 rooms, doors, about 20 cards and 1 Nightmare boss.
- **Phase 2 build order (decided Dec 2):** Phobetor is room 6, the Pursuit realm's finale after 5 normal rooms.
  1. Placeholder art and the five enemies (done, session 4).
  2. Rooms, doors, rewards and small Baku.
  3. Phobetor.
  4. Full-run iPhone test. **The gate: losing to Phobetor makes Daniel want one more run.**
  - Session 5 built Phobetor (3) before the full rooms session (2), at Daniel's request. Hazards (Falling Memory, Unstable Floor, Chasing Shadow), doors, room rewards and small Baku belong to the rooms session.
- **Session 1 was built in Phaser 3 + TypeScript** (`src/`), from an earlier version of this plan. **We have since decided to move to Godot 4** (see Tech decisions).
  - The Phaser build stays in the repo as a working reference until the Godot port matches it. Don't add features to it.
  - The TypeScript Loop engine (`src/loop/engine.ts`) and its tests (`engine.test.ts`, `src/sim/world.test.ts`) are the **spec for the GDScript port**. Port the logic and the tests together.
  - **Session 2 (Dec 2) ported it to Godot 4.7.2:** `loop/`, `sim/`, the feel test in `game/`, GUT tests in `test/`, web export + GitHub Pages CI. The TypeScript code still uses the pre-Dec 2 rules; the GDScript code is now the source of truth for behavior.
  - Once the Godot build matches the Phaser one and Daniel confirms it on his iPhone, move `src/`, `package.json` and the Vite files into `legacy/phaser/`, or delete them if he agrees.

## Card decisions and provisional choices

- **Daniel's decisions (Dec 2).** Built in the Godot version (session 2) with GUT tests; the reference and the Phaser build still use the old rules. Extra fallback added: Catchup always refills at least 15%. Still without a fallback (range-dependent, need Daniel's call): normal Frost, Heavyfoot, inverted Wrongway and inverted Freefall with nobody in range.
  - Effects that lasted "until the next card fires" (e.g. Heavyfoot) now last **until the Loop ends**. Check every card for this.
  - Cards that would do nothing alone get a **small fallback effect**, always clearly weaker than the real one. Starting values to tune:
    - Freefall with nothing airborne: a slam around the Sleeper (8 damage, radius 60).
    - Inverted Rain with nothing soaked: a steam puff (5 damage, radius 70).
    - Inverted Frost with nothing frozen: a cold burst (6 damage, radius 80, brief chill).
    - Inverted Updraft with nothing airborne: pins the nearest enemy for 0.5 s.
    - Inverted Footfall after standing still: a 1 s shield.
    - Any other card that can still produce no effect gets a similar fallback. List them for Daniel.
  - Duds fizzle only the second card (above).
- Choices Claude made where the sheet left questions open. Confirm or revise these with Daniel:
  - A missing previous target falls back to the nearest enemy.
  - Both cards in a fused pair count as Casts for Avalanche and Hallways.
  - Echo before a primed pair carries over to the next card after the pair.
  - Avalanche and Hallways always get at least 1 boulder or hop.
  - Hallways is a door-bolt that chains between enemies.
  - Enemy shots for the inverted shield cards to block now come from the Oneiroi (mimic shots) and Makura-gaeshi (pillows; blocking one cancels its flip). The placeholder Starer is gone.
  - Phobetor uses the reduced crowd control described under Session 5 below.
- Still open: **readability**. There are a lot of status markers on a phone screen, so make them clear and check them in iPhone Safari.

## Tech decisions (decided Dec 2)

- **Engine: Godot 4 (latest stable, standard version, not .NET), GDScript only.** Godot can't make web builds from C#, and web builds are how Daniel playtests. Godot builds natively for Steam, iPhone and Android, keeps real-time 3D characters possible, has no revenue share, and its plain-text project files suit Claude Code.
- **Daniel uses an iPhone and has no Mac.**
  - **Daily playtests:** a single-threaded Godot **web export**, so it doesn't need special server headers. It deploys automatically to **GitHub Pages** on every push to `main`, and Daniel opens the link in iPhone Safari, anywhere. Keep the web build light enough to run smoothly in Safari. Check this early; if it can't, tell Daniel and propose TestFlight sooner.
  - **Native iPhone builds later:** GitHub Actions macOS runners plus fastlane, uploading to TestFlight. This needs an Apple Developer account, so don't set it up until Daniel asks.
  - **Android:** a standard Godot export; he can install the file directly.
- **Steam (first commercial launch):**
  - Windows plus Linux builds; the Linux build also covers **Steam Deck**.
  - No Mac build at launch, since it needs Apple signing; add it later through cloud macOS runners if wanted.
  - Steam features (achievements, cloud saves) come from **GodotSteam**, added near launch, not now.
- **The Loop engine is pure GDScript with no scene or Node dependencies** (`res://loop/`, `RefCounted` classes). It takes the card order and game events and outputs effects. It's unit-tested headless with **GUT**, and a headless simulator can run thousands of Loops for balance reports.
- **Content is data.** `design/cards.json` is loaded at runtime. Card, Payoff and Dreamform behavior goes in registries keyed by id. Adding a card should never require editing engine code.
- **Seeded RNG**, so runs and bugs can be replayed.
- **Saving** goes to `user://` between rooms, since closing the game mid-run must be safe.

## Art direction (decided Dec 2)

- **Hades-style:** hand-painted 2D environments, with **3D characters pre-rendered to 2D sprite sheets (8 directions)**. Real-time 3D characters stay possible later in Godot.
- Use placeholder shapes for now, behind a sprite/animation layer, so placeholders can be swapped for sprite sheets without code changes. Plan each character's animation set: idle, run, dash, hit, death, and cast poses where needed.
- Daniel will hire an artist **after Phase 2 passes its gate**. First comes a style test: the Sleeper (concept, model, 4 animations) plus one painted room. That art also becomes the Steam store image.
- If any AI-generated art or audio ever ships, Steam requires a public disclosure on the store page. Ask Daniel before using any.

## Environments (decided Dec 2)

- **Camera and layout reference:** `design/art/env-isometric-v1-ai.png` (left half: floating islands seen from above). The side-scroller sheets (`env-pursuit-sheet-v1-ai.png`, `env-home-sheet-v1-ai.png`) are **rejected as layouts**; use them only for props, motifs and doors.
- **The Pursuit realm, approved:** `design/art/env-pursuit-v2-ai.png`. Dream logic: an endless corridor, an unending staircase, a repeating street. Familiar objects (benches, lampposts, flower boxes, notice boards) on **mid-value stone floors**, in a small walled arena. Modular tiles A01–A04 (floor) and B01–B04 (walls and gate). Hazards: **Falling Memory** (a marked zone), **Unstable Floor** (cracks, then erupts) and **Chasing Shadow** (a sweeping band).
- **Crimson is reserved for attacks and hazards only.** No decorative red. (Session 4: the roster painters use the threat red only on a tell; a GUT test checks this.)
- **Attack markers must not rely on red alone** (`design/art/pursuit-arena-value-check.png`): in grayscale the lunge wedge almost vanishes, and red-blind players lose it too. Every marker needs a **bright edge or core** plus a **pattern or shape cue** (chevrons inside a wedge, a pulsing bright ring, a fill that grows toward impact).
  - Session 4: every enemy tell follows this (`WorldView.TELL_EDGE` bright edge over the red fill: chevrons in the Mare's lane, a fill and bright arc growing to the Alp's cone tip, a pulsing stitched ring for the Old Hag), and so does the Falling Piano marker. `test_attack_markers_do_not_rely_on_red_alone` checks the edge's grayscale contrast against the floor and that every enemy telegraph draws it. The visual-bible page has a grayscale toggle; there's no in-game one yet.
  - Phobetor's lunge wedge, pounce circle and claw arc must follow it when built.
- **Decorative lamps must not be the brightest things on screen.** The bible reserves the strongest highlights for threats, the player and interactables, so dim decorative lamps or make them interactable.
- **Home base, approved: the Javanese Sanctuary** (`design/art/env-sanctuary-v2-ai.png`). A central pendopo pavilion with Big Baku, side pavilions (codex/library, card altar, sleeping alcove), batik curtains, frangipani and jasmine, oil lamps, a lotus pond, an exit portal; warm amber with lavender. **No crimson.**
  - **Every interactable in the game gets an icon in a diamond plus a label.** The Sanctuary's: Codex, Cards (upgrade), Baku (rest), Exit (dream realms), Rest (sleeping alcove).
  - Final art pass: make the central roof a true **joglo** (tall, steep, stacked), since the current roofs read as a generic Asian pavilion; Big Baku's saddle is blue-grey per `baku-concept-v2-ai.png`, not deep purple. No Sleeper scale check on this sheet yet.
  - **Not built in Phase 2.** It comes in Phase 3 (the Bedroom hub phase, now the Sanctuary).

## Input (decided Dec 2): touch, mouse + keyboard, and controller

Lucid ships on iPhone, Android and Steam (Windows and Linux, including Steam Deck), so every input method must be fully playable. Build **one input layer**: game code reacts to actions (move, dash, slow time, select card, swap card, confirm, back), never to specific devices. Touch stays the primary design target.

- **Touch:** floating joystick on the left half of the screen; tap the right half or the DASH button to dash; hold and drag a card to slow time and reorder. The Loop strip sits at the bottom center; the Pocket column sits above DASH.
- **Mouse + keyboard:**
  - Move with WASD or the arrow keys; dash with Space or Shift.
  - Click and drag a card to slow time and reorder. Holding right mouse or Q slows time without dragging.
  - Number keys 1–8 select a Loop slot and Z/X/C select a Pocket slot. Select two slots to swap them.
- **Controller (Xbox / PlayStation / Steam Deck layouts):**
  - Left stick moves; A/Cross dashes.
  - Hold the left trigger to slow time. While held, the D-pad moves a cursor across the Loop and Pocket. A/Cross picks up a card, and A/Cross again drops it, swapping with the card in that slot. Release the trigger to resume.
- **Rules for every input method:**
  - The input method switches automatically to whatever was used last, and on-screen hints (button icons, "drag" vs "press") change to match.
  - Every menu and reward screen must work with a controller only and with a keyboard only.
  - Bindings live in one data file. A remapping screen in options is required before the Steam release.
- **Slow motion:** time at 10%. It drains Lucidity at 35/s and refills at 4/s.
- **Tests:** GUT tests for the input layer, so the same action sequence (select slot 2, swap with slot 4, release) produces the same Loop order from touch, mouse, keyboard and controller.

## Cast and Phase 2 roster (decided Dec 2)

**Direction:** dream figures from many cultures and texts (the bestiary), not a single Greek pantheon, to avoid being read as a Hades clone. Story frame: undecided; Daniel will settle it later. One option on the table: the Sleeper's mind borrows from every dream humanity has had.

**Bestiary guardrails (binding):**
- Telegraph every slot disruption before it happens. **Never shuffle or randomly reorder the Loop.** Never force unavoidable damage.
- Folklore is cultural belief, not a medical explanation of sleep paralysis. Literary figures use the original texts only, never film or franchise likenesses.
- Living traditions need respectful adaptation and cultural review.

**Phase 2 builds one realm only. Leave the rest of the bestiary alone.**
- **Realm boss: Phobetor** (pursuit), **approved** (`design/art/phobetor-concept-v2-ai.png`). **One body with three attack modes**, each with anticipation, attack and recovery, and a **ground marker shown first**:
  - **Lunge:** a long, narrow wedge.
  - **Leap/pounce:** a circle at the landing spot.
  - **Claw sweep:** a wide arc in front; punishes standing still.
  - Scale **2× the Sleeper** (~100 px). **No zone that slows the player.** The bestiary's three-form version (charger, flying hunter, serpent) is postponed.
  - It tests movement, dash timing and crowd control. Countered by Heavyfoot and Updraft.
  - **At 50% health** he speeds up and **chains two attacks, with a clear gap between them.**
  - **Reduced crowd control:** Heavyfoot and Updraft still work, but weaker.
  - **Never changes the Loop.** Recovery windows are the player's chance to land Casts.
  - The run ends with **"Realm cleared"** and logs run time and deaths per room.
- **Enemies: built in session 4, replacing the placeholders** (`sim/world.gd`, art in `game/art/art.gd`). Looks are **approved** from `design/art/enemies-concept-v2-ai.png` as silhouette and look references; behavior comes from this table, not from captions on the sheet:

| Current placeholder | Becomes | Look and scale (Sleeper = 1.0×) | Behavior |
|---|---|---|---|
| Charger | **Mare, the Shadow Rider** | A gaunt, hunched rider with **no horse**, straddling its own stretched shadow, steering with long braided hair-reins. ~1.1×. In game, draw the long shadow on the ground as part of the silhouette; the braids are too small to read at 50 px. | One job only: the reins snap taut (the tell), then it **charges in a straight line**. Dash sideways on the tell. No cone (that's Alp's) and no weight effect (that's Tindihan's). |
| Wisp | **Oneiroi swarm** | Small, pale winged masks, ~0.4× each. | After a visible wind-up, mimics a **small version of the player's last Cast**. Area damage clears them. **No chain explosions.** |
| Starer | **Alp, the Crouching Weight** | Low and wide, ~0.8× tall, with **one enormous flat hand**. | Presses the hand down and sends a **narrow pressure cone** forward, marked first. Move out of the cone; punish its recovery. |
| Snorer | **Old Hag, the Spinner** | A faceless draped figure, ~1.0×, holding an **oversized spindle**. | Spins a **shadow circle** that slows movement until its **center knot** is struck. |
| Shusher | **Makura-gaeshi** | A living pillow, ~0.5×. | Throws a spinning pillow. On hit it marks **one Loop slot with a flip symbol**, previewed on the slot, and that slot fires inverted once. An inverted card never reacts, so it can break a Dreamform; that's the point. **It never reverses movement controls.** |

- **As built (session 4).** Every attack is move → tell (marked) → act → rest. Freezing, lifting, pinning or stunning an enemy cancels its tell. Timings live in `World.FOE`; starting values to tune:
  - **Mare:** tell 0.7 s with the charge lane drawn on the ground; the charge (430 px/s for 0.35 s) never turns.
  - **Oneiroi:** spawn in threes, 7 hp; hover ~150 px away; 0.9 s wind-up showing the copied Cast's icon, then a slow shot carrying that icon (a plain shard before you've cast). Any area damage kills one outright. Contact never hurts.
  - **Alp:** 1.0 s tell with the cone marked (170 px long, ±14°); the press hits only inside it. Then 1.2 s of recovery: it can't move, doesn't bite, and takes ×1.5 damage.
  - **Old Hag:** 0.9 s tell with the circle stitching around where you stood. The circle (radius 85) slows walking to 55%; dashing isn't slowed. It never deals damage. Striking the knot (1 hp) unravels it; otherwise it fades after 10 s. One circle per Hag.
  - **Makura-gaeshi:** keeps ~200 px away; 1.0 s tell. Its target slot pulses with a dashed frame on the Loop strip during the tell and while the pillow flies. On a hit the slot shows the flip symbol and its inverted icon until it fires; the HUD status line says so too. Never targets the slot about to fire or a Shaper. Dashing through the pillow, or a shield card blocking it, avoids the flip. The pillow does no damage.
  - **Claude's choices; confirm with Daniel:** (1) the flip mark stays with the **slot**, not the card, so moving the card out is counterplay; (2) a card never primes into a flipped slot (the inverted card couldn't react anyway); (3) the Oneiroi mimic is a shot showing the copied icon, not a scaled-down copy of the Cast's real effect; (4) the Old Hag's circle is centered where the Sleeper stood when the tell began; (5) wave 1 is Mares and Alps, wave 2 introduces one of each, later waves are random.
  - `LoopEngine.silence_next()` (the old Shusher effect) is kept and tested, but no enemy uses it.

- **Ally: Baku, in two forms (decided Dec 2):**
  - **Small Baku, the companion:** 0.65× the Sleeper's shoulder height. Travels with the Sleeper and eats one cursed dream hazard per encounter, or removes one negative slot modifier. This is the only form in Phase 2.
  - **Big Baku, at the home base (hub):** a large, stationary resident. Not built in Phase 2.
- **Concept references** (AI-generated, for direction only; never ship them, since Steam requires disclosing AI art):
  - `design/art/sleeper-concept-v2-ai.png`: the current Sleeper. Knee-length blue-grey coat with one long left tail, ivory shirt, charcoal trousers, boots, a cyan thread on the left wrist (the only cyan), gold mega mendung / kawung / crescent embroidery. v1 is superseded.
  - `design/art/baku-concept-v2-ai.png`: the current Baku, both forms. Tapir-like, cream / blue-grey / lavender / gold, an amber feeding glow, Indonesian textile motifs. v1 is superseded.
  - `design/art/phobetor-concept-v2-ai.png`: Phobetor, approved.
  - `design/art/enemies-concept-v2-ai.png`: Mare, Alp, Old Hag, the Oneiroi swarm and Makura-gaeshi, approved as silhouette and look references (behavior comes from the table above).
  - `design/art/enemy-lineup-readability-v1.png`: all of the above at true relative game scale.
  - **Proportions (decided Dec 2): realistic, ~6.5 heads tall,** as in the turnaround and the character sheet. **Not chibi:** ignore the small chibi sprites at the bottom of the v2 sheet. Readability at ~50 px comes from the silhouette (knee coat, left tail, legs and boots), the cyan wrist thread and clear animation poses, not from an enlarged head. The same rule applies to every human or humanoid character.
  - Charcoal trousers almost vanish on very dark floors, and so do the dark parts of the enemies' bodies, so keep walkable floors mid-value (as the bible says) and give characters a modest rim light.
- **Readability (from the lineup test):** the shapes are distinct at game scale. Keep them: tall pillar (Sleeper), wide trailing rider (Mare), dome with a hand (Alp), triangle with a diagonal spindle (Hag), a cluster (Oneiroi), a square (Makura), a giant (Phobetor). Mare and Phobetor share a bird-skull mask, which reads as "Phobetor's brood"; fine, as long as size keeps them apart.
- Each enemy keeps "one exaggerated feature" per the visual bible. The approved looks replaced Claude's session 3 proposals; the visual-bible page shows them from `game/bible/roster.gd`.

**Decided Dec 2 (Daniel):**
- **Final boss: the Red King** (Carroll, *Through the Looking-Glass*, original text only): a false awakening, where you might exist only in his dream. Hypnos is no longer the final boss; whether Hypnos appears at all is undecided, so don't build him.
- **Hermes and Nyx are left out** (major Hades characters). Ole Lukøje takes the route-guide and merchant role.
- **Scope: one realm's worth at a time.** Phase 2 builds only the Phobetor realm roster above. Don't implement other bestiary entries.
- **Batibat and Dab tsog are left out of v1.**
- **Story framing is undecided;** "we'll figure the story out later." Keep lore text minimal and placeholder; don't write ally dialogue or story fragments yet.
- **Run structure, for testing:** a run is 3 layers: 2 realms drawn from the realm-boss pool, then the final realm (Red King). With only one realm built in Phase 2, test runs repeat the Phobetor realm; structure the code so realms are data and new ones slot in.
- **Add Tindihan** (Javanese: the crushing weight of sleep paralysis) to the bestiary as an Indonesian pressure enemy for a later realm. It must stay distinct from Mare (charge), Alp (cone) and Old Hag (circle). Proposed: it crawls slowly toward the Sleeper with a visible trail; if it reaches you, it settles on your shoulders and makes your **dash cooldown twice as long** until you dash-break it free (3 dashes) or Baku eats it, with a clear weight icon on the Sleeper the whole time. Confirm with Daniel before building; it isn't in Phase 2.

**Still open (ask Daniel; don't build around them yet):**
- **Camera:** the visual bible specifies a fixed orthographic three-quarter view (~40° pitch, 45° yaw). Session 3 added a camera toggle to the build so Daniel can compare: top-down, ¾ iso and ¾ straight (the View button, V, or pad Y; saved in settings). Only the drawing changes; collision and speeds stay the same. Claude recommends **¾ straight with a deeper arena (~440 units)**: ¾ iso shows only ~54% of the arena's depth and would need the camera to follow vertically. Daniel's environment reference (`env-isometric-v1-ai.png`) is an isometric view from above, which leans toward ¾ iso; the iso-vs-straight choice is still not confirmed.
- **Live 3D vs sprites:** the bible says to test live 3D first; this file says pre-rendered sprites first. Keep placeholders flat and do the comparison when the first real model arrives.

## Session 5 as built

- The Pursuit currently plays one realm. Five single-wave combat rooms share a 720 × 440 courtyard. Clearing each offers three cards. Odd rooms send the pick to the Pocket, and even rooms add a Loop slot while space remains. Room 6 ends the run on defeating Phobetor. Door choices, the three Pursuit hazards and small Baku's intervention are still pending.
- Phobetor is one body at twice the Sleeper's height. His lunge, pounce and sweep each mark the ground before impact. At half health he chains two attacks with a 0.6 s safe gap. Recovery takes 1.5× damage. He has airborne immunity during pounce and a 3 s steadfast guard after control.
- Pursuer difficulty pass after playtest-007: 1,400 HP, pursuit speed 158 (205.4 at half health), a 0.65 s opening cooldown and a seeded 0.20–0.48 s cooldown after recovery (65% of that at half health). Lunge, pounce and sweep tells last 0.68, 0.75 and 0.65 s before phase modifiers. Ranged attacks can lead the Sleeper by up to 0.32 s of walking speed. Their aim locks when marked. Close range allows all three attacks.
- The courtyard has mid-value stone, a square kawung inlay, low near-side rails, dim lamps and a parallax backdrop. Benches, lampposts, flower boxes and notice boards provide cover from enemy shots. Props fade when they obscure the Sleeper. The player's Casts pass through them.
- The HUD shows room, elapsed time and boss health. End screens summarize room times, hits and deaths. The log keeps the latest 50 finished runs and lifetime counts in `user://run_log.json`. The G key and title/end-screen control toggle a saved grayscale setting. The visual bible includes the arena and boss poses.

- Playtest-010: after 0.30 s walking on a steady heading, Phobetor aims his pounce at the Sleeper's projected position at landing, within the existing leap range and arena constraints. A fresh turn, stop or dash resets the read. The circle locks on commitment. Lunge retains the earlier short lead.
- Title-screen Boss practice starts the selected boss room with full health and the standard starting Loop and Pocket. The roster comes from realm room data. Practice offers retry and return to title and is excluded from the normal run log.

- Playtest-011: allied ice cannot displace a committed boss attack. The pounce marker uses a landing point that fits his footprint and clears props. On the second attack of a chain, an inward dodge into reach favors sweep and an outward dodge into an open lane favors lunge. The fresh tell and safe gap still apply.
- The main menu offers normal runs, practice, the visual bible, controls and display settings. During combat, Menu (P or controller Start) pauses the run. Combat and rewards allow abandoning to the main menu. Finished runs also offer a main-menu exit.

### Room doors (decided Dec 2, Daniel; built playtest-012)

- **Walk-in doors.** A cleared room opens two freestanding doors near the north wall (arena `exits` in `realms.json`, currently at x 100 and 620, depth 150). The player walks onto a door's lit threshold to take it. There is no menu, so touch, keyboard and pad all work. Each door has a diamond glyph in the doorway and a label on the floor. Off-screen doors show their diamond at the screen edge.
- **Phase 2 door kinds: Card, Slot and Rest.** Card offers a pick of 1 of 3 into the Pocket. Slot is rarer: one more Loop slot (see below). Rest heals. These **replace the old rule** (odd rooms gave a Pocket card, even rooms a slot). Ally and Secret doors wait for allies and story. Rewrite (remove or upgrade a card) is deferred.
- **Slot gives no new card (Daniel, Dec 2; built playtest-015).** The Loop gets one more slot and the player moves one of their own Pocket cards into it, so the Pocket loses that card. Card is +1 card; Slot is +1 slot for one Pocket card.
- Two doors of **different** kinds are drawn by weight (seeded) among the kinds that would do something. Slot needs a free slot and a card in the Pocket, and Rest needs a lost heart. If only Card applies, a single door sits mid-wall.
- Tuning to confirm: weights Card 5, Slot 2, Rest 3. Rest heals 2 hearts.
- While the doors are open, the run clock and room time stop, and the Loop rests without firing.

### Pursuit hazards and small Baku (built playtest-014; confirmed and extended by Daniel Dec 2, playtest-015)

- **Confirmed by Daniel:** the room mix, hazards hurting enemies, and Baku's automatic bite (option A, not a tap and not "eats the first hazard it sees").
- **Which rooms:** each room lists its hazards in `realms.json`. Room 1 has none (it teaches the enemies). Room 2 has Falling Memory, room 3 adds Unstable Floor, room 4 has Unstable Floor and Chasing Shadow, and room 5 has all three.
- **Phobetor's fight has hazards too (Daniel, Dec 2):** all three, one at a time, 9–13 s apart (room data `hazard_every`, `hazard_max`). They never slow the Sleeper or touch the Loop, so his guardrails hold.
- **Timing:** the first hazard comes 4 s into a room, then one every 5.5–8.5 s (seeded) while enemies remain. At most two are live, and only one band at a time. New hazards stop once the room is empty, and live ones clear when it's cleared.
- **Hazards speed up the longer a room goes uncleared (Daniel, Dec 2):** after 15 s of fighting, the gap between hazards shrinks steadily to 40% at 60 s and stays there. Room 5's 5.5–8.5 s becomes 2.2–3.4 s, and the boss's 9–13 s becomes 3.6–5.2 s. The cap on live hazards doesn't change.
- **Falling Memory:** a 42-unit ring where the Sleeper stood, with a picture-frame square that grows inside it, while a framed picture falls toward it. After 1.2 s it lands.
- **Unstable Floor:** the 2 × 2 tile patch under the Sleeper (80 units, snapped to the floor tiles) cracks for 1.4 s, then erupts with stone shards for 0.45 s. It hits at most once.
- **Chasing Shadow:** a 26-unit band across the whole courtyard. It starts 30 units inside the wall farthest from the Sleeper and waits 1.3 s, then sweeps across at 125 units/s. It has one 76-unit gap, marked with bright bars. Chevrons point the way it moves. When it's off screen, an edge marker shows where it will cross the Sleeper's line.
- **Damage:** each hazard costs the Sleeper 1 heart. Dashing through it (dash invulnerability) avoids it. Falling Memory (14 damage) and Unstable Floor (10) also hurt enemies caught in them, but not airborne ones, so luring enemies in works. The band doesn't hurt enemies.
- **Small Baku:** follows at the Sleeper's heel and has **one bite per room**. It spends the bite on whichever comes first: a hazard that would have hit the Sleeper (a dodged one doesn't count), or a Makura-gaeshi flip mark as it lands on a slot. Its amber throat glow is bright while it can still eat and dim once it has. It never blocks, fights or takes hits.


## Earlier development handover

The following is the original session 5 handover. Its test backlog, tag numbers and tuning are historical. The Godot specifics from section 4 are in [tech-notes.md](tech-notes.md).

### Lucid: development handover (Dec 2, 2026)

This file hands development from Claude Code to OpenAI Codex.

- **`CLAUDE.md` stays the binding source of truth** for design decisions and conventions. It was written for Claude, and every rule in it applies to Codex.
- `AGENTS.md` is the short version of the rules.
- This file adds the state of the work, the Godot architecture and the context from planning chats that isn't in the repo elsewhere.

---

## 1. The game in one paragraph

Lucid is a top-down action roguelike for phones and Steam, played in landscape.

- You are **the Sleeper**, who can't wake up, fighting through surreal dreams.
- You move and dash yourself, but you never attack directly. Combat runs on the **Loop**: a strip of 4–6 cards that fire automatically, left to right, on a pulse.
- The player's skill is **reordering the Loop**: drag a card while time slows to 10%, which drains Lucidity.
- Neighboring pairs either fuse into a **Dreamform** (12 of them) or misfire into a **dud** (10 of them).
- Cards can be **inverted** by enemies or by other cards.
- The roadmap is in `GAME_PLAN.md`:
  1. Feel test (done).
  2. **First dream layer (current)**.
  3. Sanctuary hub with allies.
  4. Full dream: 3 layers, real art.
  5. Public demo.

## 2. Where we left off

### Phase 2 build order (decided Dec 2, in `CLAUDE.md`)

1. Placeholder art plus the five Phase 2 enemies: **done in session 4** (tag `playtest-004`).
2. Rooms, doors, room rewards, small Baku and the three Pursuit hazards: **not started**. This is the next session.
3. **Phobetor**, the realm boss in room 6: **built in session 5**, before step 2, at Daniel's request.
4. Full-run iPhone test. **Gate:** losing to Phobetor makes Daniel want one more run.

### Session 5 (Dec 2): what was asked and what got built

Daniel asked for the following. Everything listed is built, and the suite passes (152 tests).

- **Phobetor** (`sim/phobetor.gd`):
  - One body at 2× the Sleeper's size.
  - Three attacks, each **tell (anticipation, ground marker shown first) → act → rest (recovery)**:
    - **lunge**: a long narrow wedge, then a fast straight rush. Benches and lampposts stop it and stagger him.
    - **pounce**: a circle at the landing spot, then a leap. He can't be targeted while airborne.
    - **sweep**: a wide arc in front. It punishes standing still.
  - **At 50% HP** he quickens and **chains two attacks with a 0.6 s gap** (no marker, no damage) between them.
  - **Recovery takes ×1.5 damage**; it's the window to land Casts.
  - **Reduced crowd control:**
    - Statuses decay 2.5× faster on him.
    - Heavyfoot slows him to 60% (other enemies 30%) and chill to 75% (others 50%).
    - Control during a tell knocks him into a 0.6 s recovery.
    - Then comes a **3 s "steadfast" guard** with its own shield glyph. Further holds slide off and pop "Phobetor shrugs it off".
  - **No slowing zones. He never touches the Loop:** `sim/phobetor.gd` doesn't reference it, and a test checks this.
- **Markers** (`WorldView.draw_boss_marker`, static, reused by the bible page). None relies on red alone:
  - the wedge has chevrons and a fill that grows toward impact;
  - the circle has a pulsing bright ring, a growing fill and ticks;
  - the arc has a bright leading edge and slash marks.
- **Run structure** (`design/realms.json`, `sim/realm_db.gd`):
  - 5 combat rooms (tiers 1–5, one wave each), then the boss room 6.
  - Between rooms comes a reward pick (a card into a Loop slot on even rooms, into the Pocket on odd rooms).
  - Beating Phobetor ends the run on **"Realm cleared"**.
  - **The run log** (`game/run_log.gd`, `user://run_log.json`, the last 50 runs) records run time, per-room time, hits taken, the room you died in and deaths per room. It also prints `[run] {json}` to the console. The end screens show it.
- **Pursuit placeholder art** (`game/art/env_art.gd`, all code-drawn behind a painter registry, so final art can replace it):
  - mid-value slate floor tiles **A01–A04** (inside, edge, corner, south row), low noise, with a square kawung inlay;
  - walls **B01–B04** (door, windows, arcade, gate). Sides facing the camera become low rails, so walls never hide play.
  - the island drop below the floor;
  - **props with real collision**: bench, lamppost, flower box, notice board. They're depth-sorted by their feet and fade to 35% when they overlap the Sleeper.
  - dim decorative lamp pools;
  - a low-contrast **dream-logic backdrop** (repeating corridor, unending staircase, repeating street) with parallax.
- **Arena** (`sim/arena.gd`, template `pursuit_square` in `realms.json`):
  - one small walled square, 720×440 ground units, tile 40, start point near the south edge;
  - spawn points in the doors, arches and gate. Phobetor enters through the B04 gate.
- **Debug grayscale toggle:** the G key, or "Grayscale check" on the title and end screens. It's saved in settings and is a full-screen shader layer.
- **Visual-bible page** (title → "Visual bible"): two new sections.
  - **"Pursuit arena"**: the arena in the saved camera mode, every character on the floor, and Phobetor's three markers animating.
  - **"Phobetor, the Pursuer"**: scale against the Sleeper and 3 attacks × anticipation, attack and recovery poses.
  - Both work with the page's Grayscale and Silhouette toggles.
- **HUD:** room label ("Room N / 6" or "Phobetor"), run timer, and a boss bar with a 50% notch ("· quickened" in phase 2).
- **Tests:** `test/sim/test_phobetor.gd`:
  - each telegraph shows before damage, and each attack can be dodged during its tell;
  - recovery windows of at least 0.75 s, in phase 2 too;
  - phase 2 at 50% and the chain gap;
  - reduced crowd control versus a Mare;
  - the Loop's order, flips and silence are unchanged over a fight;
  - room 6 is the boss, and clearing it ends with "cleared";
  - death records the room.

Also done this session: the `design/decisions-from-chat.md` entries were merged into `CLAUDE.md` and marked merged.

### Not done yet (from the session 5 request; do these first)

1. **More GUT tests that were planned but not written:**
   - env art: floor luminance against `sleeper_trousers` and `enemy_body` (a difference above 0.1), and against void and backdrop;
   - decorative lamp effective luminance below `TELL_EDGE`, `sleeper_shirt` and `sleeper_thread`;
   - backdrop contrast stays low;
   - every env painter draws;
   - prop collision and `Arena.push_out`;
   - `RunLog` record and load with a temp path (`RunLog.path` is a static var for this);
   - room flow and stats in more depth.
   - Also update `test_art`: Phobetor at 2.0 relative scale; `test_attack_markers_do_not_rely_on_red_alone` should also cover the `"phobetor"` telegraph branch; the steadfast glyph should be distinct.
2. **Look at it in the browser:** run `.\godot.ps1 export-web`, then `.\godot.ps1 serve`, and open `http://127.0.0.1:8060/`. Check the arena in all 3 camera modes, the bible sections and the fight. **Nothing in session 5 has been eyeballed in a browser yet.**
3. **Add "as built" notes to `CLAUDE.md`** for Phobetor, the arena and env layer, the run log and the grayscale toggle, and extend its code-layout list with `sim/arena.gd`, `sim/realm_db.gd`, `sim/phobetor.gd`, `game/art/env_art.gd` and `game/run_log.gd`. Section 2 here has the facts.
4. Tag **`playtest-005`** once Daniel has a build to play, and give him the Pages link and a 3–5 line changelog.

### Choices made in session 5 that Daniel hasn't confirmed (ask him)

- The arena is 720×440 ground units: fixed, decoupled from the screen, and framed by the camera.
- Each combat room is **one wave**: tier N means wave N.
- Phobetor has 460 HP. This hasn't been balance-tested; watch the run log.
- He **can't be hit mid-leap**.
- **Props block walking, the Mare's charge, Phobetor's lunge (with an extra 0.45 s stagger) and enemy shots, but never the player's Casts.**
- The floor inlay is a square kawung motif, not a rosette ring, so it can't be mistaken for an attack marker.
- **A run is one realm for now:** `run.realms` in `realms.json` is `["pursuit"]`. The decided structure, two pool realms plus the Red King, needs more realms.
- After control wears off he is "steadfast" for 3 s.

### Next session: the rooms session (Phase 2, step 2)

Build these from `CLAUDE.md` § Environments and § Cast:

- doors between rooms;
- room rewards;
- **small Baku**, who eats one hazard per encounter or removes one negative slot modifier;
- the three Pursuit hazards:
  - **Falling Memory**: a marked zone;
  - **Unstable Floor**: cracks, then erupts;
  - **Chasing Shadow**: a sweeping band.
- Every hazard is telegraphed and uses the bright-edge-plus-shape marker rule.
- After that comes the full-run iPhone test.

## 3. Known bugs and risks

- **Fixed at handover:**
  - Phobetor's mane and cloak polygons folded over themselves in crouched poses, so triangulation failed. `Art._poly_fold` now falls back to the convex hull.
  - The bible arena got a negative zoom before its first layout. It's now clamped.
- **The camera mode is still undecided:** top-down, ¾ iso or ¾ straight. Daniel compares them with the View button, V or pad Y. Claude recommends ¾ straight. The default saved mode is `top`.
- **Readability on the phone** (a lot of status markers) still needs checking in iPhone Safari.
- **Cards that can still do nothing** (no fallback yet; Daniel's call): normal Frost, Heavyfoot, inverted Wrongway, inverted Freefall with nobody in range.
- **The Phaser build** in `src/` (plus `package.json`, `vite.config.ts`, `index.html`, `dist/`, `node_modules/`) is legacy and frozen. Move it to `legacy/phaser/` or delete it only once Daniel confirms the Godot build on the iPhone. `node`/`npx` is still used by `.\godot.ps1 serve` (vite).
- **`project.godot` was re-saved by the editor** in session 5, which dropped a few lines that only restated defaults (`orientation=0`, `keep_screen_on=true`, `emulate_mouse_from_touch=true`, `config/icon=""`) and the header comment. No behavior changed.
- **The web build must stay single-threaded** (no special server headers on GitHub Pages) and light enough for Safari. The HUD shows FPS at the top left for checking this.
## 5. Context from the planning chats not written elsewhere

- **Workflow:**
  - Daniel plans in claude.ai. Decisions from there are appended to `design/decisions-from-chat.md`, and the coding agent merges them into `CLAUDE.md` at the start of each session.
  - Daniel pastes a session brief, and the session ends with a pushed build, the Pages link and a short changelog.
- **Daniel's own test of success** for Phase 2 is emotional: *losing to Phobetor should make him want one more run*. Balance toward tense but fair. Every hit should feel avoidable because the marker was clear.
- **Art pipeline later:**
  - Daniel will hire an artist after the Phase 2 gate.
  - The style test is the Sleeper (concept, model, 4 animations) plus one painted room.
  - Keep every visual behind the painter registries so the art drops in.
- **Allies' dialogue and story text:** Daniel writes them. Don't write lore or dialogue; keep placeholder text minimal.
- **Out of scope until asked:**
  - other realms and bestiary entries (Tindihan is proposed, not approved);
  - the Sanctuary hub (Phase 3);
  - Steam and GodotSteam, TestFlight and Android builds;
  - a remapping screen (needed before Steam).

## Rule migration audit

Old line numbers refer to `CLAUDE.md` at `8848eb8` (playtest-011). Rows cover the entire source in order. "Log" means this document. Historical values and proposals retain their original status.

| Old lines | Rules, decisions or facts | Current home |
|---|---|---|
| 1–5 | Sleeper, platforms, landscape, automatic player-ordered Loop, fusions and duds, design references | CLAUDE.md, opening and Sources of truth |
| 7–12 | Daniel owns design, feel, cards and dialogue. Claude codes, simulates, draws and co-designs. Give direct feedback, 2–4 choices and a recommendation. Accommodate hospital shifts, iPhone playtests, playable builds and 3–5 line updates. | CLAUDE.md, Working with Daniel |
| 14–21 | Workbook export and roster counts, designer approval, report tuning, decisions override data, roadmap, art and lore authority, proposals, approved prototype feel and session-start merge/mark-only inbox policy | CLAUDE.md, Sources of truth and Binding rules |
| 23–31 | Feel gate, Phase 2 scope and order, five rooms then boss, encounter/rewards session, approved boss-first exception and iPhone replay gate | Log, Phase 2 build order and port history |
| 32–36 | Freeze Phaser as reference, port engine and tests together, use GDScript behavior, wait for iPhone confirmation to relocate legacy files and obtain consent to delete | Same log section |
| 37–44 | Gold prime, second-card release, Dreamform replaces both, dud fires first and fizzles second, refund cap and message, once-per-cycle participation, no wrap, inverted cards cannot react, Shaper skipping, 60% Echo with no fusion duplication and broken-prime release | CLAUDE.md, Binding rules |
| 45–54 | Extend durations to Loop end, weaker fallbacks, Catchup floor, Freefall slam, inverted Rain puff, Frost burst, Updraft pin, Footfall shield, report remaining no-effect cases, second-only dud | Log, Card decisions and provisional choices (all values); CLAUDE.md, Binding rules |
| 55–63 | Confirm missing-target selection, fused Cast counts, Echo carryover, boulder/hop minimums, Hallways chaining, shieldable shots and boss control. Check phone status readability. | Log, Card decisions and provisional choices |
| 65–75 | Engine and language rationale, iPhone/no Mac, light single-thread web/Pages, escalate Safari performance, deferred TestFlight/account, Android sideload, Steam Windows/Linux/Deck, deferred Mac signing and GodotSteam | Log, Tech decisions; pinned environment in tech-notes.md |
| 76–79 | Pure headless Loop, GUT and bulk simulation, runtime data and ID registries, seeded replay, safe between-room saves to user storage | Log, Tech decisions |
| 81–86 | Painted environments, eight-direction pre-rendered sprites, possible live 3D, swappable placeholders and animation sets, post-gate artist/style test/store image, approval and Steam disclosure for AI art/audio | Log, Art direction |
| 88–95 | Approved layout and limits on rejected sheets, Pursuit motifs, floor and wall modules, three hazard identities, tell-only crimson, grayscale edge plus cue on enemy, piano and boss markers, coverage and toggles | Log, Environments; CLAUDE.md, Binding rules |
| 96–100 | Highlight hierarchy, approved Sanctuary motifs and interactions, diamond plus label, joglo and saddle corrections, missing scale check, Phase 3 scope | Log, Environments |
| 102–113 | One action layer, full device support, touch-first HUD and gestures, keyboard/mouse bindings and swaps, controller movement, trigger/cursor/pick/drop/release | Log, Input |
| 114–119 | Last-device hints, keyboard-only and controller-only menus/rewards, centralized bindings, remapping before Steam, slow-time rate/drain/refill and equivalent-swap tests | Log, Input |
| 121–130 | Multicultural direction, undecided story, telegraph disruption, never shuffle, avoidable damage, folklore and cultural review, original literary texts, one realm | Log, Cast and Phase 2 roster; CLAUDE.md, Binding rules |
| 131–140 | Single boss body, tell/attack/recovery for wedge/circle/arc, scale, postponed forms, no slow zone, movement/dash/control counters, half-health chain with gap, reduced control, untouched Loop, recovery Casts, clear and log | Log, Cast and Phase 2 roster |
| 141–149 | Approved silhouette and scale, behavior table overrides captions, Mare charge only, Oneiroi mimic without chain explosions, Alp cone, Hag knot, Makura single-slot flip without control reversal | Same log section, full enemy table |
| 151–158 | Interruptible tells, all five enemies’ timings, speed, geometry, counters, immunity/contact rules, previews and eligible slots; provisional slot persistence, priming, mimic, circle placement and wave composition; retain tested unused silence | Same log section, As built (session 4) |
| 160–172 | Both Baku forms, scale and intervention limits, Phase 2 companion only, reference-only concept files, approved palette/costumes, humanoid proportions, floor/rim contrast, distinct silhouettes and exaggerated features | Same log section, Ally, Concept references and Readability |
| 174–181 | Red King finale, Hypnos deferred, exclude Hermes/Nyx, Ole Lukøje role, one realm at a time, Batibat/Dab tsog excluded, minimal lore, no ally dialogue, three-layer test plan, Tindihan proposal and approval gate | Same log section, Decided Dec 2 (Daniel) |
| 183–185 | Camera comparison, controls, recommendation and tradeoffs, unchanged simulation; flat placeholders until first-model live 3D/sprite comparison | Same log section, Still open |
| 187–193 | Single-realm room/reward flow, remaining doors/hazards/Baku, boss size/attacks/control, post-007 tuning in full, courtyard art/cover/fade, Cast pass-through, HUD, log retention, grayscale and bible | Log, Session 5 as built |
| 195–196 | Playtest-010 pounce prediction and reset, locked circle, lunge lead, data-driven full-health boss practice, retry/exit and log exclusion | Same log section |
| 198–199 | Playtest-011 committed boss path, valid landing, dodge read, safe gap and fresh tell, main menu, pause and abandon/exit | Same log section; HANDOVER.md |
| 201–209 | Portable tools/PATH, templates, helper commands, parse-error handling, export target, local serving, CI/Pages | tech-notes.md, Local development |
| 210–219 | Loop, sim, scenes, drawing/HUD/UI, palette, camera/bible, input modules, mirrored tests, realm/arena/boss, environment painters and run log | tech-notes.md, Local development |
| 221–226 | Keep main playable, push and share Pages, small clear commits, tag playtests, GUT coverage and headless pre-push verification, pure Loop/sim and presentation split | CLAUDE.md, Working with Daniel and Binding rules; tech-notes.md, Local development |

## Pursuit replay gate · Dec 3, 2026

Daniel considers the one-more-run gate passed on playtest-019. Next is the Sanctuary hub.

## Dec 3, 2026 · Sanctuary progression

Daniel approved U1 and S2 in the Sanctuary decision inbox: a single permanent rank costing 8 Shards and rotating cards and relics. Use the per-card table and economy terms recorded there.
