---
id: "FIX.663"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.793"
superseded_by: "FIX.793"
closed: "2026-12-12"
---

# FIX.663 — Miniature wall remainders after batch D4b: Rushey 3176 kit wall across a portal way, Grey Havens 1616, secret-faced doors with no course beside them, Moria/Savage Garden/Hobbiton door sides
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-11-27 (round 2 job R2b, worker on arch)
Implemented (Grey Havens 1616 west, by rule): side_small.front_width(): a miniature's open front (its Portal looks "window", no door in it,
  is_front()) opens at the larger face's scale, as wide in the world as the full room's door (2.4 units), at most FRONT_MOST (0.6) of the side so
  the miniature's own wall stands either side; side_compose plans the entrance at that width (in the side's room units: 7.21 at 1699's third),
  and side_small.lay() keeps the whole opening as the front's way (no filler closes it back to a common door's). The wall stays at the
  miniature's scale. A front with a door keeps the door's width (decided by the worker, Fable unavailable, 2026-11-27: widening 117674
  south's kit door left open slits beside its leaf). Map-wide the rule moves one entrance row: 1616:west|1699:east 2.4 -> 7.21.
Validation: preview sides bake (fix/round-2 + this); tests against it: test_side_small (new: Front), test_world_bake_found,
  test_house_walls_baked, test_open_world_kits, test_place_walls, test_side_miniature, test_side_stretch, test_side_frames, test_side_pieces,
  test_side_portals, test_side_kits, test_side_bare_edges, test_secret_faces_rows, test_side_rows, test_side_listing, test_side_compose:
  404 passed. Pictures: ~/mume/storage/tmp/round2/R2b/{before,after}/1616-{eyesW,close,play,wide}.png.
Next action: the coordinator gates; the rest of this ticket (door_bare_side list, secret-faced doors, Hobbiton/Moria) stays open.

Earlier handoff (2026-11-26, batch F job F2):
Updated: 2026-11-26 (batch F job F2, worker on arch)
Commit: fix/batch-f (this ticket's commit; F1 FIX.666 below it)
Implemented (the two real cases of closed_across_way only; the rest of the list stays open):
- Rushey 3176 south (a real bug, fixed by cause): coarse_bodies.stretch_of() took room a's whole side where both faces are drawn smaller than
  their cells and their sides stand apart (a miniature inside a miniature: the River Inn's model, 18106-18108 at 0.073, drawn inside Rushey 3176's
  rectangle at 0.333). The way 3176:south|18106:north was laid at the inn's scale along all 8 units of 3176's south line (40 tiny kit modules, a
  0.28-unit gap at the inn's corner). Now the edge stands on the smaller room's own side (18106's north line, the inn's front): 12 pieces with
  the inn's door in its middle. Map-wide the rule moves 8 edges (6 on the land, 2 in frames; Moria 37470 east 33 -> 13 pieces), all the
  same shape. In play the open world shows no kit walls (FEAT.271 step 5), so the picture barely changes; the side's data is right now.
- Grey Havens 1616 west (the wall is right; held reason named): 1699 is the Elven Village's miniature window drawn at a third beside the
  full-size street; the side is laid at the smaller face's scale (side_small.scale_of(), FEAT.210), so its knee-high crenellated wall carries
  its gate at the miniature's width (0.8 units). The census judged the window at 1616's full scale. Census rule: a way into a room drawn
  smaller opens at that room's scale (tools/place_walls_census.py way_scale_of(), scales_of()); decided by the worker (Fable unavailable),
  2026-11-26. Overturn it if a full-size way should open through a miniature's wall.
Validation: preview sides bake ~/mume/storage/tmp/preview-indemma-batchf (F1 + this); census --miniatures: 3176 south and 1616 west gone,
  closed_across_way 101 (main) -> 79; tests against the preview: test_side_small, test_world_bake_found, test_house_walls_baked,
  test_open_world_kits, test_place_walls, test_side_miniature, test_side_stretch, test_side_frames, test_side_pieces, test_side_portals,
  test_side_kits, test_side_bare_edges: 308 passed. New rule tests: test_side_stretch (a room drawn inside another), test_place_walls
  (a way into a smaller room). Pictures: ~/mume/storage/tmp/batchf/F2/{before,after}/ (3176, 1616: play, wide, close, eyes along the way).
Next action: the coordinator gates; the remaining classes of this ticket (door_bare_side list, secret-faced doors, Hobbiton/Moria) stay open.
Blockers / unverified: a new census row, door_bare_side 3176 south (the 3176 line beyond the inn's front carries nothing; open world, no kit
  walls drawn there anyway).

Filed by the laptop coordinator 2026-11-26 from batch D4b (fix/batch-d 1ca7123c0). Census: `tools/place_walls_census.py --miniatures`, list in arch:~/mume/storage/tmp/d4b.

- closed_across_way, unnamed (5): 3176 Rushey (a whole tiny kit wall across a portal way; likely a real bug), 1616 Grey Havens west, 2432 Hobbiton Square east (fence), 98544 Intertwined Paths north (tuft), 37909 Moria south (cave walls across a cleft).
- door_bare_side, unnamed (22): Moria 111037, 111038, 37255, 37323, 38135, 96685, 96765; Savage Garden 116454, 116455, 66719; Hobbiton fence/wall courses 2475, 2433, 2463; Dunland 14142, 14143; 97603, 14425, 117717, 110562, 112398, 3146, 115477.
- Class: secret-faced doors (3146, 111037, 38135, 116454, 112398) lay no course beside the opening.
- Open from MAPEDIT.1144/1145 (13235 corral): the village palisade is now the side's own piece 1.6 units out; whether the corral's north line gets its own wall is undecided.
Goal: each fixed by its shared cause or named with a held reason; then D1's counts become warn bands (FEAT after batch D).

## Grey Havens 1616 west: the user's answer, 2026-11-27
"Up to you, I do not know the room. Pick one, I will check later." Chosen by the coordinator: WIDEN the gate. The miniature's wall stays at
its own scale, but the opening into the Elven Village's window (1699) is cut at the full-size street's door width, so the way reads from the
street at eye level (a knee-high wall with a narrow slot did not). The user checks the picture later.

## Cases to check

The user, 2026-11-27: "pick one, I will check later" (the coordinator picked widening the gate to the street's door width).

| room | name | case |
|---|---|---|
| 1616 | Grey Havens street, west | The gate west into the Elven Village window 1699 is now about the street's door width (2.4 units, was 0.8); the miniature's low wall stands on both sides. |

Capture rooms: 3176, 1616

## Slice 2026-12-02 (B6 miniatures session)

- Moria 37909 south closed_across_way was a census false positive: the census put room a's offset about room b's middle. Fixed in
  fix/census-way-offset-663 @ e1876edaf (closed_across_way 94 -> 93, unnamed 1 -> 0).
- Rushey 3176 south door_bare_side: a town street side beyond the River Inn's front drawn as nothing: B5 / FIX.530 (routed to Cities).
- Hobbiton 2433 south and white-square 2463 east: not a missing wall of their own. Each bare stretch is an edge of ANOTHER
  overlapping Hobbiton miniature's room on the same line (2422's held west side, hobbitonsquare 2423's way west into 123196, 2429-2431's
  north faces). Which miniature owns a shared line is a design question, with a Fable adviser via the Coordinator.
- PARKED, not to land: fix/land-rests-663 @ 09420e124 (side_frames.rests() for in-place miniature rooms in the land pass). Dry run
  (storage/tmp/b6-rests): door_bare_side 110562 and 14425 close, but T0 fails on rest:east/14427#0 (held twin, unseen) and
  overlap_sides rises 9 -> 14. Finding: storage/rootcause-2026-12-02/findings/bm-rests-land-pass.md.

## Decision 2026-12-02 (Fable, user away; storage/decisions/fable-2026-12-02-hobbiton.md)

> 2026-12-02, Fable (user away): Hobbiton 2463 east and 2433 south are not overlaps: Hobbiton's miniatures abut (no rects
> intersect; 7 touching pairs in the map, all Hobbiton/Bywater), so the layout stays as placed. Rule: one course per closed
> stretch, and a hold is a hand-over. Back to back, the room across owns a stretch where it lays its own course; where it lays
> nothing (open lone face, held side, drawn way without a course) the closed room lays its whole stretch; never inside a way's
> opening. Larger/older-owns refused; moving miniatures apart refused (only 2 true rect overlaps exist, a-stone-farmhouse/a-wooden-barn
> and large-tent/large-tent-2: MAPEDIT.1319). Built once at the source (rests and the land hold) with the double-walls fix and a
> contract test, not alone now; fix/land-rests-663 stays parked. 123196-123205 have no realised rect: separate placement matter.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (medium): handoff says landed/fixed and names main commit 13ff9e161
- the branch field was: fix/round-2@13ff9e161

## Covered by FIX.793 (2026-12-02)

This defect is one case of root-cause ticket FIX.793, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.793's proof must cover: when FIX.793 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.793

A kit wall remainder case of one course per closed stretch (Hobbiton, Rushey). Closed 2026-12-11 in the Track C triage: duplicate of FIX.793.
