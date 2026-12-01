---
id: "FEAT.430"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.430 — Room props tool for agents: show, swap, add, pin and remove props with a before/after preview, and a check against silent losses
## Goal and scope

The user, 2026-11-30: "Sounds like we need a better set of tools for editing props for you?" While dressing the Blue Mountains (FEAT.285) an agent edited data/overlays/readings.json as raw JSON and used `add` to swap one kind for another; `add` makes the hand layer own the room (tools/props_bake.py hand_rooms), so three rooms on main lost their words' other props. No check saw it. One command, e.g. `tools/room_props.py`, is the only way agents edit a room's props:

- `show ROOM`: what it draws and why, item by item (words, reading, flag set, hand), what is suppressed, what was dropped and for which reason (the bake's own outcomes).
- `swap ROOM KIND LOOK`, `put ROOM PROP [--n N] [--at X,Y --facing D]`, `remove ROOM ID`, `suppress ROOM KIND`: each needs `--why` (the words quoted, or "ours: ..."), checks that the kind, look and piece exist, keeps the file's one-line lists, and prints the undo.
- Before writing, a dry run of the same decision code as the bake for that room: items before, items after, and every item lost. Losing an item not named in the command is refused.

## Acceptance

- `swap` on a room that draws five things changes one and keeps four (a test on a fixture room).
- A hand-written `add` or `props` that would drop kinds the words place is reported with those kinds by the check, unless the entry says it lists the whole room.
- The preview and the bake share one code path; no second set of rules.

## Validation

Unit tests on fixture rooms; the dry run compared with a landed bake for the Blue Mountains rooms; the plain gate.

## Decisions and evidence

Existing parts to build on: tools/props_bake.py (--dry-run, --report diffs against today; needs a dump from tools/bake_props.gd), props_where.py, props_looks.py, the client's overlay editor (src/runtime/editor/props/overlay_editor.gd), tools/zone_rooms.py, tools/asset_find.py. The case: commit 1232a9ac4 (feat/bm-props2-285). Skill indemma-curate-rooms should use the tool once it lands.

## Handoff / resume

Updated: 2026-11-30 Europe
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: check whether props_bake.py can decide one room from a saved dump, then build `show` first
Blockers / unverified: whether the dump can be reused between edits without a Godot run
