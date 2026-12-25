---
id: "PERF.155"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "8e8eb864baa3 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.155 — Every drawer declares its shader kinds; a shader known only from a walk fails the census
## Goal and scope

Request: the user, 2026-12-18, after a 6 s freeze entering a cave on the laptop: "Why were they missing? How can we find
out really all combinations?"
Outcome: the held set (data/render/warm_kinds.json) comes from the code and the shipped data, never from a walk alone.
Every script that draws its own meshes or materials is a warm_drawn owner and declares its kinds through the same code it
draws with; kinds whose vertex format depends on baked data are read from the shipped bake (as CaveShellDraw does since
PERF.18's fix); a walk only proves the set (a drawn-but-not-held kind in a walk fails the tour).
Depends on: PERF.18 fix branch perf/warm-missing-kinds-1218 (cave shell, land bake).
Constraints: ADR 0419 (every drawn kind before entry), PERF.126's owner API (warm_drawn), tests guard rules not map state.

Fact and owner: the held set: tools/warm_kinds_census.gd (owners, catalogues, walk); ShaderWarmup.SHIPPED.

## Acceptance

- tools/warm_kinds.sh: no material is held by the walk alone (today 55 materials, 88 of 184 kinds); the census lists any
  that is and fails --check.
- A walk (perf tour, load test) that prints "drawn but not held" fails.
- The laptop walk through a cave, Bree and the river shows no compile freeze.

## Validation

warm_kinds_smoke (walk-only materials = 0), the tour's unheld count = 0 on the test machine and the laptop.

## Decisions and evidence

2026-12-18 census of main: 184 kinds (walk 88, catalogue 84, figure 12); walk-only materials: rock_mass, water_surface,
side_piece, horizon, fire, lamp_glow, cave_formation, terrain_land, waterfall, way_piece and 45 more (list:
run `tools/warm_kinds.sh` and read the source column). The cave shell's stale 207 entry is the example of the failure:
its format changed with the bake (FEAT.453 step 4) and nothing noticed until the user froze in play.

## Handoff / resume

Updated: 2026-12-18 (Europe; laptop PERF.155 session)
Commit: branch perf/warm-owners-1218 @ 51a80773db (contains perf/warm-missing-kinds-1218); PLEASE LAND sent
Implemented: the rule (warm_kinds.sh --check and warm_kinds_smoke fail on any material held by the walk alone, and on a
script under src that does not load); owners' overs are paired before the walk; warm_drawn owners for every drawer the
walk named (shaders, Label3D, the StandardMaterial3D of object views, chimney shaft, one-way marks, place cover, side
pieces, waterfalls, window guides, portal icon twins, roof fascia and its twin, ContainerView stand-ins).
Walk-only materials 53 -> 0. The last four no current code draws: they went unseen in three recorded walks and
expired (an unshaded glow the material kinds no longer make; the deck planks' normal-mapped source, which RoomTrees
draws only through Palette.shade; two cull-off variants), with cave_shell_top's stale format 207.
Validation: test machine: tools/warm_kinds.sh --check current, 0 walk-only (figure 12, catalogue 176, walk 18);
quick_gate --landing +warm_kinds_smoke +shader_warmup_smoke PASSED (6 of 6, python 267); handover_check ok.
Next action: land. Still open from Acceptance: a walk printing "drawn but not held" failing the tour; the laptop
cave/Bree/river walk without a compile freeze (needs the user's eye after landing).
Blockers / unverified: none.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
