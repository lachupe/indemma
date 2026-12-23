---
id: "FEAT.578"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["slot_switch_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:18Z"}
---

# FEAT.578 — Slots hold a command, an alias, a skill or an action switch; a key bound to a slot runs what stands there
## Goal and scope

The user, 2026-12-09: "user can put anything on the slots - command, action, binding. THe slots themself have no bindings,
bindings come with the element assigned. You can add a binding to the slot, though. Btw this provides mechanic - usually
bindings have exact command. We can bind a slot and the exchange what the slot has and executes."

Design section "Slots and the quick panel". Runs today: `#bind F5=#slot 3`, a bare `#slot N` presses the cell, a cell holds
a skill or a command. To build: a cell may hold an alias by name and an action's switch (a press turns the label on or off,
the cell shows which); the system layer binds no slot key (the templates do); a cell shows the key of what it holds when
that has its own binding, else the slot's; a rule may exchange a cell's content and the bound key follows. FEAT.370's quick
panel cells are the same cells filled by `#quick` rules.

Fact and owner: find the owner of 'what a cell holds' with tools/facts.py who action_buttons.gd; no second store of cells

## Acceptance

- F1 bound to slot 1 runs the new content after `#slot 1 =...` from an action, with no rebinding.
- A cell holding an alias that has its own key shows that key; a cell holding an action's switch shows on or off.

## Validation

Rule tests on made cells and bindings; quick_gate.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.575 and FEAT.577 (the slot keys move into the templates)
Blockers / unverified: FEAT.575

### 2026-12-12 (UX Track 5a, spec 5.2)

Settings › Client Settings › Slots & Quick is the slot editor (src/runtime/hud/slots_page.gd): every cell with its key (the
held command's own binding first, else the slot's), a cell holds Empty, a command (label, line, asks), an alias by name, or
a skill or spell, written through ActionButtons.put()/put_command(); the #quick buttons are listed as text. A click on an
empty cell opens it on that slot. Not done: an action's switch in a cell (on/off shown), and the system layer's slot keys
moving into the templates (FEAT.577).

## Refresh 2026-12-22

Both blockers are done (FEAT.575 and FEAT.577) and the slot editor landed with e323b49c8f (2026-12-12). Left: an action's switch in a cell, and a rule that exchanges a cell's content. ADR 0452 (slots ship without keys) now decides the keys.

## New lead 2026-12-22

Taken over from the session "Client" by the session "UX & UI track: finish and land" (edit machine), at the word of the user. The work is on merge/client-1222 @ cd504c9ae9, not final; 407759b05b is not to be landed. Fresh reviews per ticket run now; the full Godot run follows about 16:00.

## Note 2026-12-23

The user looked at the seven Client pictures (New profile form, setup page, aliases list, place buttons, event rules, timers, long Sell button) and was asked whether the Client branch may land with this look once its tests are green. Answer, relayed by the session Wrapping up in the night of 2026-12-22 to 23: "Yes, land it". Pictures: <storage>/client-1222/pictures/1222-2325 and 1222-2110.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: slot_switch_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
