---
id: "FIX.1203"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "bca573bbb597 2026-12-17"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "separate reviewer (not named)", "day": "2026-12-16", "sha": "bca573bbb5", "verdict": "land", "check": ["room_windows_smoke"], "source": "status board, message de36e42c19a3, from mume-bf: VERDICT LAND on bca573bbb5", "landed": "bca573bbb597 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["dae8fc8d4622eb3b28845310017992e3"]
verification: {"visual": "707 A Hunting Cabin shows no window outside its walls"}
topic_plan: "self"
fast_check: "room_windows_smoke"
deep_check: "a picture of 707 after landing, from the request's camera"
visual_proof: {"landed": "bca573bbb597 2026-12-17", "scope": "44e8fb24562818d1c1106982da3f3398fee4bd55b5e9efc72594ef6beacf8cdb", "cameras": ["707|285.37:34.6:156.85:241.5:14.3"], "pictures": ["<keep>/finds/after-pictures/FIX.1203/99dd6b031dc82d79f1d80bf6a8db9e1d6e9a3c9b443bc38c4f1251b8216e0daf-2026-12-22-707-player.png", "<keep>/finds/after-pictures/FIX.1203/563e6dd4500698f7f66cf15fd525aec4a345218d4ecdaaa416b83e324287d74a-2026-12-22-707-overview.png"], "condition": "707 A Hunting Cabin shows no window outside its walls", "head": "f8f05de054525a51b6ecc9060fa08fe56ebda73f", "reason": "yes: from the player's camera at A Hunting Cabin 707 no window frame, pane or shutter stands on the slope or over the water where they hung in the player's picture (fix1203.png, release v0.3.0, independent verifier); whole-room view fix1203-whole.png: no window anywhere round the cabin or the dock"}
closed: "2026-12-22"
---

# FIX.1203 — A window is a finish of the wall it sits in: RoomWindows places windows on the room's grid side, so they hang in the open beside smaller or squeezed houses
## Goal and scope

Request: the user, 2026-12-17: "Pull new tickets, one with the windows is critical". Request dae8fc8d4622eb3b28845310017992e3 (2026-12-16 21:58, the user's install), room 707 A Hunting Cabin: "the hunting cabin got windows outside of the cabin". Picture: <keep>/finds/request-pictures/dae8fc8d4622eb3b28845310017992e3.webp (three lit window frames with shutters standing in the open on the slope below the cabin, on no wall).
Cause (Stabilization session, read from the code): RoomWindows.build() (src/runtime/rooms/room_windows.gd, FEAT.612, landed 2026-12-13) places frames, panes and shutters at `normal * (half + WALL_CENTER_OUT)` of the room's grid cell on every side whose neighbour is open (open_outside()), by room words (inhabited()), never by the wall that actually stands there. A house drawn smaller than its cell (a squeezed or small room, a house model, a cabin on a slope) leaves the windows in the air. It is the same class as TownFacades (C1, ADR 0402): a second writer on the side line that does not ask the stretch owner. Not caused by the 2026-12-16 facade removal: the ground-floor window code is unchanged by it.
Outcome: a window stands only in a wall that owns its stretch: a kit's window panel (the bake), a model's own windows (ModelWindows), or a window slot of the owning face read from the side record; RoomWindows' own placement on the grid side is deleted, with a forbid.
Depends on: ADR 0402, ADR 0403 (one wall a stretch), FIX.793.
Constraints: ADR 0212 (one fact, one writer); principle 1 (the old path deleted, a forbid); keep ModelWindows (it dresses a model, not a side).

Fact and owner: side.stretch_owner (bake/side_pieces/side_stretches.py:plan); windows on a side need a row (new: rooms.side_windows or a slot field of the stretch record).

## Acceptance

- No window frame, pane or shutter stands where no wall is: a map-tier rule check that every window node lies inside a drawn wall piece's box (kit piece or model), over sampled rooms including 707.
- RoomWindows' grid-side placement is gone and forbidden; lit windows remain where a kit panel or a model carries them.
- 707 A Hunting Cabin shows no window outside its walls.

## Validation

The rule check above; a picture of 707 after landing.

## Decisions and evidence

Filed 2026-12-17 by the Stabilization session (request intake). Duplicate check: task_index.py find "windows outside", "RoomWindows", "floating windows": no open ticket on this defect (FEAT.633/FIX.793/MAPEDIT.1453 name RoomWindows for the facade windows already removed).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: delete RoomWindows' side placement (or make it read the owning face's window slots), add the forbid and the rule check
Blockers / unverified: whether any kit-walled house loses all lit windows; count before deleting

## Independent review

Reviewer: a separate reviewer, 2026-12-16. Judged SHA: bca573bbb5. That is the landed commit. Verdict: LAND. Original: status board, message de36e42c19a3, from mume-bf.

## Independent review 2026-12-16 · bca573bbb5 · separate reviewer (not named)

- reviewer: separate reviewer (not named)
- day: 2026-12-16
- sha: bca573bbb5
- verdict: land
- check: room_windows_smoke
- source: status board, message de36e42c19a3, from mume-bf: VERDICT LAND on bca573bbb5
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request dae8fc8d4622eb3b28845310017992e3 (<keep>/finds/remote/records), room 707, camera pose 285.37:34.6:156.85:241.5:14.3, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing bca573bbb597 2026-12-17. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests dae8fc8d4622eb3b28845310017992e3)

## Picture check

Capture rooms: 707

## Verification 2026-12-22: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1203/99dd6b031dc82d79f1d80bf6a8db9e1d6e9a3c9b443bc38c4f1251b8216e0daf-2026-12-22-707-player.png
- <keep>/finds/after-pictures/FIX.1203/563e6dd4500698f7f66cf15fd525aec4a345218d4ecdaaa416b83e324287d74a-2026-12-22-707-overview.png
