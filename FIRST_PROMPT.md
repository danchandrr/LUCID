Paste this into Claude Code as your first message, from inside the `lucid` folder:

---

Read CLAUDE.md, GAME_PLAN.md, design/cards.json and reference/feel-test-v2.html before doing anything.

Then set up the real project:
1. Initialize git and a Vite + TypeScript + Phaser 3 project in this folder. Keep design/, reference/ and the docs where they are.
2. Port the Loop engine from the reference build into src/loop/ as pure TypeScript with no Phaser imports. It must cover all 20 cards (normal and inverted), all 12 Dreamforms, all 10 duds and every combat rule in cards.json. Read card data from design/cards.json.
3. Write Vitest tests that prove each Dreamform triggers, each dud cancels both cards, the refund is capped at once per Loop, inverted cards never react, nothing crosses the Loop boundary, and a broken prime fires the card on its own.
4. Rebuild the playable feel test in Phaser with the same controls and feel as the reference (landscape, joystick, dash, Loop strip, Pocket column, hold-and-drag slow motion).
5. Run it with `npm run dev -- --host` and give me the URL to open on my phone.

Don't add new cards or change any card's design. When you're done, give me a short changelog and list anything in the reference build you couldn't match.
