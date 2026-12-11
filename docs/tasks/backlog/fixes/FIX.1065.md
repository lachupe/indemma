---
id: "FIX.1065"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-11 (Europe, worker of the Bug Fixes session)
Commit: branch fix/1065-far-land-spikes, WIP (see below); not to land alone
Implemented: fault (1) diagnosed; one client half coded. What stands beyond Fornost's town (102589, space:fornost-erain, storey 0) is
InstanceSurround's rock: a ring 0-100 units north and east of the town, 6 to 16 high in ledges on 16-unit tiles, dark rock colour (a headless
probe of the drawn meshes; the skirt is not drawn there, the frame has a shell plane). Two causes. (a) Client, SurroundField: a tile knew
only the holes of the first tile its flood reached; past the town's edge those were nested spaces' footprints, so no ground hole was near and
sample() made it rock (the frame has one underground room, 3857). Coded on the branch: one flood per land kind (footprint, rock, ground,
sea; the sea's own flood of FIX.223 folded in), the flood reaching the land cap's box, and a rule test (instance_surround_smoke
check_nearest_land: red on the old code, green now). (b) Bake, bake/frame_land.py make() `if shell:`: fornost-erain is a frame the cave shell
draws (its cellar), so every open point past its open rooms' 2-cell spread is ROCK, left to the surround: 24100 of the frame land's 36864
points, its whole border; FrameLand draws no land and no far plane there.
Validation: instance_surround_smoke, instance_sea_smoke, place_envelope_smoke, frame_land_made_up_smoke, chimney_shaft_smoke (map),
instance_cache_smoke (map; one red run under memory pressure, green on rerun) all pass at the WIP. No picture: workers do not capture.
Next action: a design call (Fable or the coordinator), then one branch: which frames count as "inside the rock" in bake/frame_land.py (a
surface town with one shelled cellar should get open land and its far plane past the town, not rock), and one owner of rock in a frame with
land (the bake's kind plane, not SurroundField's nearest-hole rule). With (a) alone the ring at Fornost turns to nothing at all (FrameLand
leaves ROCK points to the surround, the surround now says ground and draws none there), so (a) waits for (b).
Blockers / unverified: fault (2), building walls and storeys too high for the miniatures, not reached (candidates: the distance dial's
STRUCTURE class shrinks a building model far off, src/runtime/world/building_front.gd size_structure(), while walls and side pieces keep
their height). Findings: fix-1065-findings.md in the storage folder's tmp/hunt.
