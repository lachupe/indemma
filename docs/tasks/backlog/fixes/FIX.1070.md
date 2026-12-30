---
id: "FIX.1070"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1d1876007290 2026-12-18"
requests: []
dropped_requests: ["FIX.998", "c4a630448ffc72babc4c5b0b47c6e246", "63fa2b3d0611567a8ebb38ea1e6986c7"]
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1070 — Frame land under a house model: InstanceSurround cuts a modelled room's rect by layout membership while the window hides its Ground (the body outside), so the frame's land shows a hole
## Goal and scope

Found by the Codex review of FIX.998 (its report review-terrain.md in the storage folder, the finding on bake/land_inputs.py:449). In a frame
with land (frame_land.bin), a room under a house model is hidden by the window while the body is outside (MapWindow.update_owners(),
turf_walled), but InstanceSurround cuts its rect from the frame's land by layout membership alone
(src/runtime/world/instance_surround.gd claimed_cut(), around lines 449-462 and 507). Stand outside a modelled house in a child
footprint that stays visible: the frame land has a hole where ground_owners says the surround owns the point. FIX.998 found 49
such rooms drawn in frames.

Fact and owner: `ground.owner` (bake/ground_owners/ground_owners.py:compose: such a room is `floor:<room>` over the surround since
FIX.998); the frame's reader InstanceSurround.claimed_cut() still decides alone (the facts row's ticket lists it).

## Acceptance

- In a frame with land, a room a house model may hide keeps the frame's land until its floor draws (MapRoomView.floor_drawn()).
- InstanceSurround reads the record's condition instead of layout membership; its own decider deleted.

## Validation

tests/drawn_ground_smoke.gd frame part counting a room under a house model as drawn only while its floor draws (today it uses the
shell predicate alone, which is why it stays green); a view outside a framed modelled house.

## Decisions and evidence

- Pre-existing (before FIX.998); kept out of that branch by the coordinator's brief.

## Handoff / resume

Updated: 2026-12-11 (CET)
Commit: none
Implemented: nothing (filed)
Validation: none
Next action: move InstanceSurround.claimed_cut() onto the ground owner record's floor condition
Blockers / unverified: none

## Check 2026-12-17

Verdict: still real. Today's ground owner record holds 122 rooms in surround frames with `floor:<room>`. On main,
InstanceSurround.claimed_cut() still cuts by layout membership and the shell predicate. No runtime file lists the frame's held rooms
(land_inputs.bin `held_rooms` is world-only). The surround key (key_of) has no floor-drawn state, and MapWindow.update_owners()
does not rebuild the surround. The acceptance settles what the player sees, but the fix is more than one problem: a baked list of
frame held rooms (a bake contract, a bake needed), claimed_cut reading it with its own decider deleted, the surround key and a
rebuild on floor toggles, and the drawn_ground_smoke frame part. Left for a planned branch; nothing started.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: a hole in the frame land under a house model is visible, but no room was pictured; the note also says nothing was done yet (filed)

Look at: one of FIX.998's 49 frame rooms under a house model, from outside in the child footprint

Pictures:

## Refresh 2026-12-22

Landed 2026-12-18: 1d18760072, 254501893a, 487f159f15 (a frame's land under a house model's room waits for its floor). The handoff ("nothing (filed)") and "nothing started" in the check of 2026-12-17 are older than that. Reviewed before landing (the record did not say so): LAND (<storage>/ticket-analysis-1216/review-1070.md). Open: the named check (tests/instance_surround_smoke.gd).

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: fixed in code and baked data, nothing seen in the game yet. Closes after one look on the landed build (view in the House kit capture list).

## Request link 2026-12-22

found by a code review of FIX.998; no player reported it (requests none. dropped FIX.998, which held camera unclear: the text of FIX.998 names request c4a630448ffc72babc4c5b0b47c6e246, request 63fa2b3d0611567a8ebb38ea1e6986c7; say whose request it is with task_index.py set FIX.998 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Request link 2026-12-22

these requests belong to FIX.998; only the note of the first drop brought their ids into this record (requests none. dropped c4a630448ffc72babc4c5b0b47c6e246, which held camera in room 5942 at 5074.58:34.96:692.6:159.2:32.7. dropped 63fa2b3d0611567a8ebb38ea1e6986c7, which held camera in room 3906 at 3044.73:38.05:-403.11:1.5:52.4)

## House kit check 2026-12-30

Fix 1d18760072 is on main and its rule was read as right by the review of 29 December. Closed on the landed fix: the look on the landed build that the review asked for was not made.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
