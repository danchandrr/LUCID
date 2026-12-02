# AGENT_PROTOCOL.md: Claude Code + Codex co-coding

Daniel switches between two coding agents on LUCID:
- **Claude Code**, which starts from `CLAUDE.md`
- **Codex**, which starts from `AGENTS.md` and then reads `CLAUDE.md`

This file sets the rules for **how the agents hand work to each other**. `CLAUDE.md` stays the only source for game rules, state and conventions. If the two files disagree on game rules, CLAUDE.md wins. If they disagree on handoffs, this file wins.

---

## 0. The situation
- Only one agent works at a time. Daniel switches when one hits its usage limit, often **in the middle of a task and with no warning**.
- So assume you can be cut off at any moment. Leave the repo in a state the other agent can pick up without asking anything.
- Treat the other agent as a teammate. If its code isn't how you'd write it, leave it alone unless the task needs it changed.

## 1. Session start (every time)
1. Run `git status`, `git log --oneline -8` and `git tag --list "playtest-*" --sort=-v:refname | head -3`.
2. Read the **NOW** block at the top of `HANDOVER.md`. If `Holder` names the other agent, you are taking over a session it never closed. That's normal.
3. **Uncommitted changes:** never discard them with `reset`, `checkout --`, `restore`, `clean` or a forgotten `stash`. Commit them as they are, **locally**:
   `wip(<other agent>): unverified state at handover`
   If the cut-off came mid-edit, a file may be half-written, so check it before you build on it.
4. **Unpushed commits** (`git status` shows "ahead of origin"): they haven't passed the test gate yet. Run `.\godot.ps1 test` before you add anything.
5. Merge the decision inbox (`design/decisions-from-chat.md`) as CLAUDE.md describes.
6. Set NOW: `Holder` = you, `Since` = date and time. Then continue from **Next step**. Don't restart the task, redo finished steps or tidy up first.

## 2. While working
- **Branch:** stay on `main`, which is the workflow CLAUDE.md uses. A push redeploys the Pages build, so:
  - **Commit locally often:** after every working step, roughly every 15–20 minutes. `wip:` commits are fine locally.
  - **Push only when green:** `.\godot.ps1 test` must exit 0. Never push a `wip:` state.
- **Commit messages:** prefix with `[claude]` or `[codex]`.
- **Keep NOW current:** update it in the same commit as each step. If you're cut off, NOW is all the next agent has.
- **Scope:** touch only what the task needs. No drive-by refactors, renames, reformatting, reordered imports or folder moves. Don't delete files or folders you didn't create in this task. Put ideas under *Suggestions* in NOW for Daniel to decide.
- **Match the file you're in:** follow its existing patterns, even if you'd write it differently.
- **Never:** `push --force`, rebase or amend commits that are already pushed or that the other agent made, `git reset --hard`, `git clean`, delete branches or tags, or rewrite history.

## 3. Godot and repo rules (both agents)
- Use `.\godot.ps1` (`test`, `import`, `run`, `export-web`). Don't call a different Godot binary.
- Don't hand-edit `uid=` values or `ext_resource` ids in `.tscn` or `.tres` files. Let Godot regenerate them with `.\godot.ps1 import`.
- Never commit `.godot/`, `build/` or `node_modules/`.
- Edit `project.godot` and `export_presets.cfg` only when the task requires it, and say so in NOW.
- `.gitattributes` enforces LF (`.ps1` stays CRLF). Don't override it.
- `design/cards.json` is Daniel's data. The tuning and card-change rules are in CLAUDE.md.
- **Playtest tags:** check the latest `playtest-NNN` first (step 1) and use the next number. Only tag a pushed, green build, and never reuse or move a tag.

## 4. Shared files: who edits what
| File | Rule |
|---|---|
| `CLAUDE.md` | Only the active agent edits it. It's the single source for rules and state. |
| `AGENTS.md` | Stays a short pointer for Codex. Never copy the rules into it. |
| `AGENT_PROTOCOL.md` | Change it only when Daniel asks. |
| `HANDOVER.md` | NOW block at the top, then the latest handover. Older sessions move to `design/decisions-log.md`, as they do now. |
| `design/decisions-from-chat.md` | Claude chats append to it. Coding agents only merge entries and mark them merged. Never delete entries. |
| `design/decisions-log.md` | Append only. Never rewrite the other agent's entries. |

## 5. Ending a session
When the task is done, or you can tell you're close to your limit:
1. Commit everything. Unfinished work is fine; tag it `wip:` and leave it unpushed.
2. Update NOW. If something is pushed and green, also update the handover text below it, as you do now.
3. If the task is finished, tested and pushed, set `Holder: none`.

If you're cut off before this, section 1 lets the next agent recover.

---

## NOW block template (top of HANDOVER.md, above "Latest handover")
```
## NOW
Holder: claude | codex | none
Since: 2026-12-02 21:00
Task: Room doors and reward flow (CLAUDE.md, "Current phase")
Done: door scene, 2 of 3 reward types, tests for both
Next step: add the Lucidity reward to the door choice, then wire it into the room flow
Pushed: yes up to abc1234 | no, 2 local wip commits
Unverified or broken: room flow edits not yet tried on touch
Files touched: game/..., test/...
Suggestions for Daniel: (optional)
```

---

## What Daniel pastes when switching agents
> Continue LUCID. Read AGENT_PROTOCOL.md, then the NOW block in HANDOVER.md, and pick up from Next step.
