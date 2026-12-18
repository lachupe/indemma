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

Updated: 2026-12-18 (Europe; laptop PERF.155 session)
Commit: branch perf/warm-owners-1218 @ 81647b4881 (contains perf/warm-missing-kinds-1218); WIP, not handed over
Implemented: the rule: `warm_kinds_census.gd` walk_only(); `tools/warm_kinds.sh` lists every material held by the walk
alone and `--check` fails on any; `tests/warm_kinds_smoke.gd` checks it (plus a unit check of walk_only). The census now
pairs owners' overs before it takes the walk, so an over claims a kind a walk also holds. New warm_drawn owners, each
through the code it draws with: CaveFormationDraw, CoverClutter, FireView, FxShow, MapHorizon, HorizonView,
WayInlayLook, PropLights, OpeningDark, Palette (canopy, both, faded overs), SurroundSea, SurroundCover (tufts),
SideDraw, SteadyLabel, RoomAttach (land and water ground), LocalSpaceRoot (footprint ground), WaterReaches (sheets,
falls, crash), Waterfalls (sheet, spray, opening, face), WayMaterial (over the palette), RoomWindows, WorldTerrain
(sampled_lit ring), MapTerrain (water sheet), BodyMarks (body_shell over figures), RoomObjectView (every procedural
kind the prop rules and ContainerView name), ChimneyShaft, OneWayMark, PlaceCover. Walk-only materials 53 -> 14;
every shader file and Label3D now has an owner.
Validation: on the test machine tools/warm_kinds.sh: 203 kinds (figure 12, catalogue 155, walk 36), 14 materials
walk-only; warm_kinds_smoke fails only on those 14 (every other check passes). No gate run yet.
Next action: the 14 StandardMaterial3D left (all from MaterialLibrary): see-through twins (transparency 1 or 4, cull
off; PortalIcon place_model faded_material, Chamber via MapRoof/WindowRoofs, MaterialLibrary.see_through) need an owner
that declares the twin of each catalogue material it can be made of (an over on the source's std id, or
see_through on the catalogue's sources); cull off + vertex colour on a skinned format 3087; plain unshaded (f 23),
unshaded+emission (f 23), shaded+emission (f 23), shaded+vertex colour srgb (f 15), shaded+normal map (f 0, kept),
cull-off unshaded on vertex-only meshes (f 1). The walk trace (which node drew each kind) is in the session notes:
perf155-walk-trace.txt; re-run it with a temporary print in ShaderWarmup._examine and MaterialLibrary.keep.
Then: gate (quick_gate --landing --add-test=warm_kinds_smoke --add-test=shader_warmup_smoke), PLEASE LAND.
Not done from Acceptance: a walk that prints "drawn but not held" failing the tour.
Blockers / unverified: the new owners' pieces were checked only through the census (no errors, no unread entries).
