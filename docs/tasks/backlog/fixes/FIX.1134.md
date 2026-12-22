---
id: "FIX.1134"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5ed6f9560e 2026-12-13"
closed: "2026-12-14"
---

# FIX.1134 — One ground palette: ground_edges.py copies GroundKinds.COLOURS and RoomFloor.COLORS; move it to one shared data file
## Goal and scope

`bake/layout_py/ground_edges.py` holds another literal copy of the ground palette (GroundKinds.COLOURS, RoomFloor.COLORS). Its parity fixture checks the copies agree; it does not make one owner. Move the palette to one shared data file that GDScript and Python both read.

Fact and owner: look up with `tools/facts.py who ground_edges.py`; add the row if none

## Acceptance

- The palette lives in one data file; GroundKinds, RoomFloor and ground_edges.py read it; no literal copy is left.
- 3l's output does not move.

## Validation

tests/test_fact_owners.py, the ground parity test, tools/quick_gate.sh.

## Decisions and evidence

Found by the Codex review of feat/layout-3l-ready (FEAT.599, 2026-12-13); out of that fix's scope.

## Handoff / resume

Updated: 2026-12-13 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: extract the one rule and point both callers at it
Blockers / unverified: none

## Closed 2026-12-13

Merged by Bake reshaping: one palette in data/vocab/ground_colours.json, read by Vocab (GDScript) and bake.shared.vocab (Python); the three copies and their copy-parity checks deleted; fact ground.palette in docs/contracts/facts.json.
