---
id: "FIX.1065"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.1065 — Warrior's Relaxation Room: broken ground on the far land and building storeys too high at miniature scale
## Goal and scope

The user, 2026-12-10, from their install 86c4c606 (request e8736060f6aa631f7d540842ec1fe8ec, Warrior's Relaxation Room 102589), verbatim:
"broken grounds, walls and storeys of the building are too high for the miniature versions"

Two faults in one look over the town at night: (1) the far land beyond the town is drawn as dark jagged spikes against the sky ("broken grounds"); (2) the town's miniature buildings get walls and storeys at full height, too high for their miniature scale. Related: FIX.370 (miniature side pieces at the wrong size), FIX.998 (broken terrain under models).

Picture: `<keep>/finds/request-pictures/e8736060f6aa631f7d540842ec1fe8ec.webp`

Fact and owner: not looked up (`tools/facts.py who storey`, `who far`)

## Acceptance

- The far land seen from the town has no spikes against the sky.
- A miniature building's walls and storeys scale with the miniature.

## Validation

quick_gate; a picture of the room's view.

## Decisions and evidence

- 2026-12-11, Bug Fixes session: filed from the user's request (intake).
- 2026-12-11, Bug Fixes session (design call, ours): the frame's own storey decides whether it is "inside the rock", not whether it holds
  any shell room. A frame whose storey has rooms under the open sky is a surface place: its land past the open rooms is open ground with
  the far plane; a shelled cellar on another storey, or a few underground rooms, does not turn its surface to rock. Rock in a frame with
  land has one owner, the bake's kind map (bake/frame_land.py inside_rock(), fact frame.land_rock); SurroundField draws what the kinds say
  and its nearest-hole fallback to rock is deleted.

## Handoff / resume

Updated: 2026-12-11 (Europe, worker of the Bug Fixes session)
Commit: branch fix/1065-far-land-spikes (fault 1 done, fault 2 open; no Fixes trailer)
Implemented: fault (1), the dark jagged rock round Fornost's town (102589, space:fornost-erain). Bake: frame_land.py make() makes a point of
a shell frame rock only when its land comes from a storey with no room under the open sky (inside_rock()); fornost-erain's storey 0 has 56
open rooms, so its land past the town is open ground to the far plane, its cellar 3857 keeps the shell's rock. Client: FrameLandFile.cap_of()
hands the kind plane's rock; in a frame with land SurroundField's rockness is that plane (bilinear, its border carried past the land), the
nearest-hole fallback to rock is deleted; in a frame with no land the nearest-of-rock-and-ground rule stands, with one flood per land kind
(footprint, rock, ground, sea) so every tile knows the nearest of each (the fallback is unreachable). Fact row frame.land_rock.
Validation: tests/test_frame_land.py (two new rules: a surface town with a shell cellar is open to its border, a storey of caves and roofed
rooms is rock; red on the old make()), frame_land_made_up_smoke check_rock_kinds and check_rock_cap (red on the old rockness),
instance_surround_smoke check_nearest_land (red before the floods); all Python tests reading frame_land (195), instance_surround, instance_sea,
place_envelope, chimney_shaft, instance_cache, space_shell, instance_floors, upper_storey_town, elostirion_roof, drawn_ground smokes pass,
on the current bake. Waits for the package bake: Fornost's baked kinds still say rock past the town, so until the bake the client draws that
rock as the kinds say (the ring stays); after it, a look at 102589 from above (no rock ring, open land to the far plane) and
tests/test_frame_water_baked.py on the new frame_land.bin.
Next action: fault (2), walls and storeys too high for the miniatures. Candidate, unverified: the distance dial's STRUCTURE class
(DistanceDial.structure_at(), src/runtime/world/building_front.gd size_structure()) shrinks a building model far off or zoomed out, while a
town's walls and side pieces (SideDial LINE, the rooms' own wall kits) keep their height; check what the user means by "the miniature
versions" against the picture first.
Blockers / unverified: no picture taken (workers do not capture). Goblin-town-like frames: a storey with one open field among caves is now a
surface place; the caves' points stay SHELL (nearer a shell room), only land nearer the field than any cave is open.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 136bb805dc and 6da274767a (12-11) address the far land; miniature storey height half unverified, no picture
