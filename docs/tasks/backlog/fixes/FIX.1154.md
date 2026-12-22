---
id: "FIX.1154"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-15"
---

# FIX.1154 — The mine cart model exceeds its reserved width and fails props_smoke
## Goal and scope

Give the mine cart enough space in the room so a neighbour does not overlap its drawn sides.
Fact and owner: prop_piece.floor_clear and the mine_cart dimensions in data/props/rules.json.

## Acceptance

- The drawn cart fits the space the placement reserves, while keeping ways clear.
- Keep the existing size and clearance checks. Check the effect on all cart appearances before a visual decision.

## Validation

Run `./run.sh --headless --script tests/props_smoke.gd -- --map=data/map` on the test machine.

## Decisions and evidence

2026-12-15. Reproduced on main 62d7b7c48e, also with the native trial and the placement branch.
The check reports the same extent (1.650035, 1.276442, 0.975211). The current width setting is 1.65,
the footprint radius is 0.6 and the allowed width including tolerance is 1.25. No model or rule changed
on the performance branches.

## Handoff / resume

Updated: 2026-12-15 (Europe/Berlin)
Commit: perf/114-room-queue
Implemented: reproduction only
Validation: `<storage>/perf/room-decode-1215/props-main.log` and props-control.log
Next action: check model axes and footprint with the visuals owner.
Blockers / unverified: visual choice and placement coverage.

## Superseded by FIX.1156 on 2026-12-15

The same width failure is tracked for acceptance in [FIX.1156](FIX.1156.md). Commit f57870684d67 turned the model to align its long axis with the reserved length. The unchanged props check passed and all 17 drawn carts in the comparison fit. Four views of furnished room 52 show clear paths between carts and to the stairs. This replaces the earlier handoff above.
