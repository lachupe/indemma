---
id: "FIX.1174"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No interior walls visible from the street before entry or after exit", "scenario": "Interior walls appear on entry and remain available between rooms"}
topic_plan: "self"
fast_check: "Inspect actual interior wall visibility outside, inside and back outside in space_shell_smoke"
deep_check: "Check fading, reload and a second model-covered miniature with a visible street wall"
landed: "48486dd6a13f 2026-12-17"
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "fresh Claude (Sonnet) reviewer", "day": "2026-12-17", "sha": "0cc4c6f2e2", "verdict": "land", "check": ["space_shell_smoke"], "source": "<storage>/reviews/claude/fix-1174-miniature-walls.md, last delta b82821a18b..0cc4c6f2e2: VERDICT LAND", "landed": "48486dd6a13f 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["58af840149f616f500ed6ef091120bc2"]
visual_proof: {"landed": "48486dd6a13f 2026-12-17", "scope": "bdc39ed2744419d9c358bfd9e73da80bc93db8b7ee24ca2c3c4b632b1cd7c280", "cameras": ["117078|3496.54:48.71:1256.98:348.5:39.5"], "pictures": ["<keep>/finds/after-pictures/FIX.1174/3f9a47e73e7d22279fe42bb3df1ceb8c57f574258a8321ce2d1942a65f298c97-2026-12-22-117078-player.png", "<keep>/finds/after-pictures/FIX.1174/721122203c484bbca002612bfcda3073cddb38bf5c52f2510b26e199efc1fb1e-2026-12-22-117078-overview.png"], "condition": "No interior walls visible from the street before entry or after exit", "head": "f8f05de054525a51b6ecc9060fa08fe56ebda73f", "reason": "yes: no interior walls show from the street at 120219 before entry or after exit, same camera (120219-street-before.png, 120219-street-after.png); inside 117641 they show (117641-inside.png); 117078-overview.png: roofs closed over the inn and its neighbours, no interior wall in view (release v0.3.0, independent verifier; figure moved by the console; second miniature not photographed)"}
closed: "2026-12-22"
---

# FIX.1174 — Hide miniature interior walls outside, reveal on entry and hide again on exit
## Goal and scope

User clarification, 2026-12-15, on the street view from the Sign of the Prancing Pony Inn 117078

> One bug is that the walls should not be drawn until you enter the miniature.

## Covers

| Report | Evidence |
| --- | --- |
| FIX.1172, Pony street view, request 58af840149f616f500ed6ef091120bc2 | “And i also just realized that the WALLS around the pony inn are the walls of the INNER ROOMS. This broke down some time ago.” |

## Findings (2026-12-16, mume-b3, on origin/main 6dc2b9d99d and its bake)

A probe (headless, full map) listed every visible GeometryInstance3D within 4 units of a shelled miniature's model, outside the model,
from the street, inside and back on the street, for the Pony (117078 / 117079) and the Bree gate tower (120219 / 117641):

- From outside, nothing of the inner rooms draws round either model on today's bake: only the street's own lamp and props, a
  neighbour's roof and ground, and a SideDraw bank tile west of the Pony. The user's picture (timber wall pieces along the Pony's
  street front, outside the model) came from their install's older bake; it does not reproduce on main.
- Inside, NO wall of the miniature's rooms draws either: the room views hold empty wall holders (unnamed Node3D groups), props and a
  door leaf. The second half of the acceptance ("entering reveals the interior walls") fails today.
- The rooms' sides are not the room views' to draw. The bake lays an in-place miniature's own sides at the room's scale
  (bake/side_pieces/side_miniature.py own_side(), side_small.py), and SideDraw's window-level tiles draw them, apart from
  LocalSpaceRoot.apply_shell()'s room-view toggle. Rooms under a building model are side_small.model_rooms() "building" rows, held
  by the model (hold_proofs "model", TAKEN_OFF with the body inside), so with the model on nothing is laid for them, and with it off
  nothing either. A fix makes one owner show those sides exactly while the body is under the shell: the bake lays them (held, not
  dropped) and the game's SideDraw pieces of a shelled space follow LocalSpaceRoot.under_shell(), or the room views draw them.
  Decide which with tools/facts.py who on the side's owner (FIX.793's one owner per stretch) before writing.
- Probe: tests/probe_1174.gd in the worktree of fix/1174-miniature-walls (untracked; run with tests/run_all.sh probe_1174). The
  check for the smoke: the same listing as assertions in space_shell_smoke (guard tower and decaying tower; the Pony leaves miniatures
  with FIX.1172).

## Findings (2026-12-16, worker on fix/1174-miniature-walls): the walls DO draw outside, the probe was blind

- The probe above filtered by each GeometryInstance3D's AABB; headless, a MultiMeshInstance3D's AABB is empty, so every SideDraw kit
  wall (all multimeshes) was dropped from the listing. Listing SideDraw's `Kit_*` holders instead: on main 6dc2b9d99d and its bake the
  Pony's inner kit walls (117079 north/west/south, 117610 west/north, the front way's) and the gate tower's (117641 north/west/south) draw
  from the street, inside and back on the street alike (Pony 17 of 18, tower 11 of 11). The user's report reproduces.
- Cause: the side stage's model rooms (bake/side_pieces/side_small.py model_rooms(), `over`) knew building models (edges.json.gz `models`)
  and only the FRONT room of a way-in model ("portal", from the front way's portal model); nothing told it which rooms a miniature's shell
  covers, so the other rooms' kit walls were laid as ordinary world walls, never `inside_only`. The front room's lone faces were already
  inside-only, listed with that one room alone.
- Fix (bake): the edge step writes `shells` {space: {model, rooms}} into edges.json.gz (bake/edges/houses.py miniature_shell(): a room of a space
  shown as a miniature whose front way, on a side, carries a model file of its own; one row a room in the ROOM piece, summed in per_room.sums()).
  side_small.table_over() takes those rooms as building rooms and table_buildings() makes each shell one group, so every kit wall and doorway
  of the miniature is laid and listed `inside_only` with all its rooms; the game's InsideOnly/SideKitDraw already show such a wall only while
  the body stands in one of the listed rooms (fact miniature.shell_rooms). Non-kit sides of those rooms are held "model" as a house's are
  (the decaying tower's top 117951 loses its land-scale rock and thicket sides).
- Check: tests/space_shell_smoke.gd walls_follow() counts the drawn kit holders of each shelled miniature's rooms from the street, inside,
  in another of its rooms and back on the street (Pony, gate tower, decaying tower). On today's bake it is red for the Pony and the gate tower
  exactly as reported; it turns green only with the package bake (NEEDS BAKE). Python: tests/test_edges_houses.py ShellOfAMiniature,
  tests/test_side_small.py ShellRooms.

## Handoff

- Branch fix/1174-miniature-walls: NEEDS BAKE (edge step and side stage). Unverified until the package bake: the smoke's walls_follow green,
  the Shipped side test with the shells, reload and camera fade (walls follow the room, not the shell's fade).

## Request picture

<keep>/finds/request-pictures/FIX.1174.webp

## Acceptance

- Outside a miniature covered by a building model, no interior wall draws, including when the camera fades the model. The entrance, exterior model and adjacent street walls retain their normal behaviour.
- Entering reveals the interior walls. Moving between rooms keeps them available. Returning outside hides them again, including after reload.
- Prove this with the Pony before conversion and retain coverage on another miniature. Converting the Pony to town scale cannot resolve this ticket.

## Investigation

LocalSpaceRoot.apply_shell in src/runtime/world/local_space_root.gd already toggles room views based on under_shell. The street screenshot shows extra walls. Identify the actual geometry and its owner before changing anything. Check for geometry rendered independently of the room view and for later visibility changes. Preserve ordinary unshelled buildings.

## Validation

Extend space_shell_smoke to observe the rendered wall geometry through the full transition. Its current room visibility assertions alone cannot rule out a separately drawn wall. Compare street, inside and return captures at the same camera angle, then repeat on a retained miniature.

Capture rooms: 120219 117641 117943 117950 117078 117079 117610

## Review (mume-b3, 2026-12-16)

Read the whole diff of fix/1174-miniature-walls at fd62c86c60. One owner decides which rooms a miniature's shell model covers: `shell_of()` in bake/edges/houses.py, carried through the edge table as `shells`. The side stage reads it as building rooms, so each kit wall of such a room is `inside_only` for the whole shell. The game's existing inside-only rule draws them, so the game code is unchanged. The queued summary compares the shell too, so a changed shell re-runs the sums. There are no comments and no machine paths, and the facts row has its drawn_check. The Pony landed at town scale (FIX.1172), so it is no longer a shelled miniature: the proof uses the Bree gate tower (120219 street, 117641 inside) and the decaying tower (117943 / 117950), with the Pony rooms kept in the pictures for the street view. Proof comes after the package bake: space_shell_smoke is red on today's bake, as the bug predicts, and should turn green. VERDICT LAND.

## Independent review

Reviewer: a fresh reviewer, 2026-12-17. Judged SHA: 48486dd6a1. That is the landed commit. Verdict: LAND. Original: <storage>/reviews/claude/fix-1174-miniature-walls.md.

## Independent review 2026-12-17 · 0cc4c6f2e2 · fresh Claude (Sonnet) reviewer

- reviewer: fresh Claude (Sonnet) reviewer
- day: 2026-12-17
- sha: 0cc4c6f2e2
- verdict: land
- check: space_shell_smoke
- source: <storage>/reviews/claude/fix-1174-miniature-walls.md, last delta b82821a18b..0cc4c6f2e2: VERDICT LAND
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 58af840149f616f500ed6ef091120bc2 (<keep>/finds/remote/records), room 117078, camera pose 3496.54:48.71:1256.98:348.5:39.5, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 48486dd6a13f 2026-12-17. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

decided by the words: 'the WALLS around the pony inn are the walls of the INNER ROOMS' is the fault this ticket fixes, and its findings reproduce that report. The intake held the request for FIX.1172, which started from the same words, so both carry it (requests 58af840149f616f500ed6ef091120bc2)

## Verification 2026-12-22: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1174/3f9a47e73e7d22279fe42bb3df1ceb8c57f574258a8321ce2d1942a65f298c97-2026-12-22-117078-player.png
- <keep>/finds/after-pictures/FIX.1174/721122203c484bbca002612bfcda3073cddb38bf5c52f2510b26e199efc1fb1e-2026-12-22-117078-overview.png

## Decision 2026-12-23

The user was asked "Should the Bree guard tower's uncovered outer walls show from the street?" (show them / hide them) and answered 2026-12-23: "Show them" (FIX.1556). FIX.1174's rule stays for interior walls and for walls the model covers; outer walls of a miniature that its model does not cover show from outside, as FIX.1273 asked.
