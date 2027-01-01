---
id: "FIX.2509"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Pull"
verification: {"visual": "After the next bake no loose rock hangs on the cliff beside the Wolf Gate (the two 8345 views of MAPEDIT.1814)"}
topic_plan: "self"
fast_check: "tests.test_side_pieces"
deep_check: "bake side check T0/T1, pictures of 8345"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Pull"]
stage: "handed-over"
branch: "fix/cliff-rocks-0101@4b36e0963f"
worktree: "mume3d-me-rocks"
stage_note: "gated; independent review still to do"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Pull", "machine": "archalpha", "worktree": "mume3d-me-rocks", "branch": "fix/cliff-rocks-0101@4b36e0963f", "started": "2027-01-01T05:28:40Z"}
---

# FIX.2509 — Loose rocks, stones and scree hang in the air on cliff faces (63,326 pieces map-wide), seen beside the Wolf Gate at 8345
## Goal and scope

Request: review of the pictures of MAPEDIT.1814 (2027-01-01, main 7905a77fa8): pale pointed boulders are stuck on sheer dark rock with air under them beside the Wolf Gate (8345).
Outcome: a loose rock, stone, rubble, scree or mound on steep ground sits in the rock with all it shows, or is not there; the same rule for the whole map.
Constraints: docs/contracts/bake-rules.md; sides stay closed (T0).

Fact and owner: the footing of side pieces, `bake/side_pieces/piece_footing.py` footing(); no registry row names it.

## Acceptance

- After the next bake no loose rock beside 8345 has air under it.
- The bake's side check prints no T1_loose_hangs warning.
- Closed sides stay closed in the bake's T0 check.

Capture rooms: 8345

## Validation

- tests/test_side_pieces.py: the loose_rock tests, red without the rule.
- After the bake: the two views of MAPEDIT.1814 at 8345.

## Decisions and evidence

- Cause: footing() read the ground under half the visible radius only, and grew a piece up to three times taller to reach down a slope. The outer half hung over the drop and the grown piece became a spike. The check used the same half disc.
- Count, by seating the recorded pieces again under the new rule (no bake): of 138,341 loose pieces in the open 63,326 hang by more than 0.05, 2,127 of them by more than 2. Under the rule none hangs, 1,432 go, 16,384 shrink.
- Not covered: lip_crag pieces, which stand beside their cut by design. The thin lip on the near side of the gate is the bright top of a solid rock slab; no lip_crag stands within 60 units, so it is another piece, not traced.
- The black patch in the same picture is a separate fault, see FIX.2466.

## Handoff / resume

Updated: 2027-01-01
Implemented: in the bake; visible only after the next bake.
Blockers / unverified: side closure over the whole map until a bake has run.
