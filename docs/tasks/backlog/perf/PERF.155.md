---
id: "PERF.155"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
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

Updated: 2026-12-18 (Europe; laptop performance session)
Commit: ticket only
Implemented: nothing yet (the two worst owners are in perf/warm-missing-kinds-1218)
Validation: none
Next action: list the 55 walk-only materials by their drawing script; make each an owner; then the census rule.
Blockers / unverified: none
