# Lucid

Read [AGENT_PROTOCOL.md](AGENT_PROTOCOL.md) first: Claude Code and Codex share this repo and hand off mid-task.

Lucid is a landscape, top-down action roguelike for phones and Steam. The Sleeper cannot wake up.
The player moves and dashes through surreal dreams while cards fire automatically from left to right.
The player spends Lucidity to slow time and reorder the Loop. Adjacent cards can fuse into Dreamforms or misfire into duds.

## Working with Daniel

- **Daniel** is the game designer and playtester. He owns the world, the feel and the cards, and he writes the allies' lines. He is a doctor working hospital shifts, so sessions are short and irregular, and he mostly playtests on his **iPhone**.
- **Claude Code or Codex** (one at a time, per [AGENT_PROTOCOL.md](AGENT_PROTOCOL.md)) writes the code, card logic, balance simulations and placeholder art, and acts as a co-designer.
- Daniel wants **honest, direct feedback** on design choices, not reassurance. When a creative decision is open, offer 2–4 concrete options and say which you'd pick.
- Every session should end with a **playable build** he can open on his iPhone and a 3–5 line changelog.
- The coding role applies to Codex and other agents. Keep ally dialogue for Daniel and placeholder story text minimal.
- Keep main playable. Make small, clearly named commits. Add GUT tests for every new card, reaction, combat rule, enemy behavior and input action. Run the headless suite before every commit and push.
- Push each change so CI redeploys the single-threaded web build. Give Daniel the [Pages link](https://danchandrr.github.io/LUCID/) and tag each build he playtests as `playtest-NNN`.

## Sources of truth

- [Card data](design/cards.json) comes from Daniel's `design/Lucid_Prototype.xlsx` and holds 20 cards, 12 Dreamforms, 10 duds, two normal reverse orders and 14 combat rules.
- [Game plan](GAME_PLAN.md) covers vision, run structure, allies, progression and roadmap.
- [Visual bible](design/art/visual-bible-v1.md) sets palette, shape language, camera, readability gate and Loop visual grammar.
- [Character sheets](design/art/character-sheets-v1.md) define the character designs.
- [Dream bestiary](design/lore/dream-bestiary-v1.md) holds 49 sourced entries and binding guardrails.
- [Card ideas](design/card-ideas.md) are Daniel's proposals awaiting approval.
- [Approved prototype](reference/feel-test-v2.html) sets the feel every build must match for movement, dash, slow motion, pulse rate and controls.
- [Decision inbox](design/decisions-from-chat.md) collects Daniel's planning decisions from Claude in claude.ai. At session start, merge unmerged entries into this guide, with detail in the linked decisions log, then mark them merged. Otherwise leave the inbox alone.
- [Realm data](design/realms.json) defines realms, rooms and arenas.
- [Input bindings](game/input/bindings.json) define actions across devices.
- [Art palette](design/art/palette.tres) defines color roles and sourced swatches.

## Binding rules

Ask Daniel before changing card designs or combat rules. Tuning numbers is allowed. List each change. Daniel's approved decisions take precedence over conflicting card data. Update the data to match.

- The first card of a pair **primes**, shown with a gold glow. The second card releases the Dreamform or the dud.
- **A Dreamform replaces both cards' normal effects.**
- **A dud: the first card fires normally and only the second card fizzles.** It refunds 15 Lucidity, at most once per Loop. Show it as "[second card] fizzled: [dream logic]".
- Each card joins at most one Dreamform per cycle. Shapers and pairs don't cross from the last slot back to the first.
- Inverted cards never react. Invert and Echo skip over shapers to reach the next eligible card.
- Echo repeats the next card at 60% strength and never duplicates a Dreamform.
- If the player reorders after a card primes and the pair breaks, the primed card fires on its own.
- Effects formerly lasting until the next card last until Loop end. Give otherwise ineffective cards a clearly weaker fallback and list them for Daniel. See [values and outstanding cases](design/decisions-log.md#card-decisions-and-provisional-choices).
- Only the player reorders the Loop. Reordering preserves the firing timer and spent slots. Slow time runs at 10%, drains 35 Lucidity/s and refills at 4/s.
- Telegraph every attack, hazard and slot disruption. Damage must be avoidable. Phobetor never alters the Loop and no zone in his fight may slow the player.
- Crimson is exclusively for attacks and hazards while telegraphed. Every marker needs a bright edge plus a shape or pattern visible in grayscale. Reserve the strongest highlights for threats, the player and interactables. Every interactable gets a diamond icon and a label.
- Portray folklore as cultural belief. Use original literary texts and avoid franchise likenesses. Adapt living traditions respectfully and obtain cultural review.
- Never commit or ship AI-generated art. Keep concept and readability PNGs untracked. Ask Daniel before using AI art or audio. See the log for the Steam disclosure decision.
- Content is data. Register card, Payoff and Dreamform effects by ID. New content should require no engine edits. Use `ArtPalette.c("role")`. Raw colors in game and sim code require `# palette-exempt`. Use LF endings.
- Keep Godot 4.7.2-stable standard, GDScript only and GL Compatibility. Keep Loop and sim pure and headless-testable, with seeded simulation and scenes for rendering, input and UI. The approved technical, input, art and roster decisions in the log are binding.

## Current phase and next task

Phase 2 builds only the Pursuit. Five combat rooms offer card picks, followed by Phobetor in room 6. Walk-in room doors (Card, Slot, Rest), small Baku and the Falling Memory, Unstable Floor and Chasing Shadow hazards are built, in every room from room 2 and in Phobetor's fight (see the [log](design/decisions-log.md#pursuit-hazards-and-small-baku-built-playtest-014-confirmed-and-extended-by-daniel-dec-2-playtest-015)). Daniel considers the replay gate passed on playtest-019. Phase 3 has started. Normal results lead to the saved Javanese Sanctuary, where the Sleeper can rest with Big Baku and leave through the portal for a fresh Pursuit. Daniel approved one permanent card upgrade rank for 8 Dream Shards and the rotating night market (U1 and S2 in the decision inbox). Practice uses base cards. The detailed increments and stock are in design/decisions-from-chat.md. The Weaver now runs the Workshop with a code-drawn idle pose and provisional service dialogue for Daniel to revise.

## Open questions for Daniel

- Which camera reads best on iPhone: top-down, three-quarter iso or three-quarter straight? Are status markers clear? Compare live 3D and sprites when the first model arrives.
- Which fallbacks fit normal Frost, Heavyfoot, inverted Wrongway and inverted Freefall without targets? Confirm the provisional card and enemy choices in the log.
- Confirm courtyard size and inlay, single-wave rooms, the one-realm run, prop blocking and Phobetor's balance, airborne immunity and control guard.
- What frames the story? Does Hypnos appear? Confirm Tindihan before building it for a later realm.

## Read when needed

- [Decisions log](design/decisions-log.md) holds approved specs, enemy table and timings, open choices, sessions and the [old-rule audit](design/decisions-log.md#rule-migration-audit).
- [Technical notes](design/tech-notes.md) cover tooling, commands, code layout and the Godot implementation.
- [Latest handover](HANDOVER.md) covers the latest playable session and remaining work.
