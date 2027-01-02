---
id: "FIX.2509"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "After the next bake no loose rock hangs on the cliff beside the Wolf Gate (the two 8345 views of MAPEDIT.1814)"}
topic_plan: "self"
fast_check: "tests.test_side_pieces"
deep_check: "bake side check T0/T1, pictures of 8345"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Pull"]
landed: "0964d1fab2f8 2027-01-02"
landed_work: "6d5d9790390c"
review: {"reviewer": "a01320c429029d2fd", "model": "opus", "day": "2027-01-01", "sha": "0964d1fab2f8", "verdict": "land", "check": ["test_side_pieces.py", "test_wall_slopes.py"], "remaining": "look at 8345 and 16351 after the bake; T1_loose_hangs in a real bake; time on a quiet machine", "source": "<storage>/topics/town-reports-1231/REVIEW-rocks-round3.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "0964d1fab2f8 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: look at 8345 and 16351 after the bake; T1_loose_hangs in a real bake; time on a quiet machine; a review of what landed (3 commit(s) with changes after the judged 0964d1fab2f8); camera unclear: the text of FIX.2509 names MAPEDIT.1814; say whose request it is with task_index.py set FIX.2509 --request=ID, or --drop-request=ID --note=WHY where it is only quoted"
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
- tests/test_wall_slopes.py: a closed drystone wall over a cut, and rocks in a dip under the room's floor; red at 4b36e0963f.
- After the bake: the two views of MAPEDIT.1814 at 8345.

## Decisions and evidence

- Cause: footing() read the ground under half the visible radius only, and grew a piece up to three times taller to reach down a slope. The outer half hung over the drop and the grown piece became a spike. The check used the same half disc.
- Count, by seating the recorded pieces again under the new rule (no bake): of 138,341 loose pieces in the open 63,326 hang by more than 0.05, 2,127 of them by more than 2. Under the rule none hangs, 16,384 shrink.
- Correction (2027-01-01): "1,432 go" counted one pass only; 4b36e0963f lost 4,834 loose pieces net (161,603 to 156,769), failed T0 on 3 sides and left 22 closed sides walkable.
- Rework 277e966c3c: where a rock no longer fits, or sinks so deep that it closes the side on paper only, close_side() lays a filler that shows (show_side()). Real side stage over the whole map, offline, against main: T0 to T12 failures 0, hanging 0 (61,795), newly walkable closed sides 0, loose pieces 158,171 (161,603), CPU time with one worker 365 s (260 s).
- Second rework 0964d1fab2: no thicket fillers on rock or wall sides (1,010 sides had them at 277e966c3c); own kind made bigger, then stakes, fence or cliff rock by place; growth at most 4.5 high; at most 1.0 past the band; no such fillers in Moria. Whole map against main: T0 to T12 failures 0, hanging 0 (61,795), newly walkable 0, sides open to the eye 1,710 (3,403), pieces 650,090 (639,781), CPU time with one worker 724 s (260 s) on a busy machine.
- Left open: 1,334 rock, wall or other built sides where nothing fits; three sides open to the eye that were not on main (111468:west, rest:south/97472, rest:west/110193), all shut in T0.
- Not covered: lip_crag pieces, which stand beside their cut by design. The thin lip on the near side of the gate is the bright top of a solid rock slab; no lip_crag stands within 60 units, so it is another piece, not traced.
- The black patch in the same picture is a separate fault, see FIX.2466.

## Handoff / resume

Updated: 2027-01-01
Implemented: in the bake; visible only after the next bake.
Blockers / unverified: the look in the game until a bake has run; side closure was proven offline with the real side stage.

## Independent review 2027-01-01 · 0964d1fab2f8 · a01320c429029d2fd

- reviewer: a01320c429029d2fd
- model: opus
- day: 2027-01-01
- sha: 0964d1fab2f8
- verdict: land
- check: test_side_pieces.py, test_wall_slopes.py
- remaining: look at 8345 and 16351 after the bake; T1_loose_hangs in a real bake; time on a quiet machine
- source: <storage>/topics/town-reports-1231/REVIEW-rocks-round3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Scope, 2027-01-01

Review round 3 asked whether 'never bushes alone' covers every settled side (1,018 settled closed sides are growth only, main 1,047). No: the user's words of 2026-12-31 were about the paths beside houses, FIX.2463 carries them; this ticket is not widened. To look at after the bake: 16351 north (gap to the eye 1.01 to 4.61 at a drop), 8345, 111468 west, 97472 south, 110193 west.
