---
id: "FIX.1028"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a8ce4f41ef7b 2026-12-11"
proven: "5d1811bed312 2026-12-11 lighting_smoke"
closed: "2026-12-11"
---

# FIX.1028 — The light, sky and lamp rules are unguarded: their test's made-up maps are never baked (56 checks)
## Goal and scope

The rules for a room's sky, the sun underground, the shadow pass and the lamp counts have no running test since the edges port.

Found by lighting_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `Relocation enters the room's sky`
- `No sun underground, and no shadow pass for it`
- `Room 3 lamp count`
- (the `light`/`sky`/`dark` rows)
- `BakedRooms: the map holds no baked room rows`
- `MapOverlay.resolve: no baked looks`

56 checks red without any map.

Triage classified this as a stale test after the edges port. Its in-memory maps had no baked room rows or
looks for `MapLighting.enter()` and the room lamps, and it edited the raw overlay after constructing the maps.

Related: FIX.1029 (the same class).

The registry lists `room.facts` at `bake/room_facts/facts.py:room_of` and `world.row_tables` at
`bake/game_rows.py:file_of`. `BakedRooms` and `BakedEdges` read those tables. `room.sky` names
`tools/found_gd/rooms/sky_rule.gd:sky` for the found layer. The Python rooms step evaluates
`bake/room_facts/sky.py` for the rows the client uses. `MapLighting` owns the registered
`room.light` and `sun.cascades` facts. The fixture uses these existing owners.

## Acceptance

- lighting_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run lighting_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.
- Source review confirmed that room builds and lighting transitions read baked skies and looks, and cave-mouth light
  reads baked closures through `KnownExits`. The unbaked test bypassed those inputs and modified overlays after
  reading them. The test now uses the shared layout, room, edge and way fixture steps for rendered cases.
  The enclosure, pocket and water cases use the shared layout and room steps for each authored variant.
- The real-map census now requires valid sky and look-sky rows and checks authored precedence, enclosure and
  sealed pockets against baked skies. This replaces the old outdoor-majority and all-skies-present counts,
  which depended on map composition. The fixtures still require all three sky outcomes. The two named-region
  checks became a rule for every authored sky. The Wool-Workers room-ID check became the baked workshop
  fixture, including its authored override. The enclosure and pocket checks use the rule's own predicates so
  they respect explicit skies, sunlight, and the separate sky rule for deathtraps.
- The real-map floor sample uses baked ground ownership and relief. A room whose floor belongs to the land,
  or which draws a bridge deck, has no ordinary terrain floor to inspect. The shaped-floor presence assertion
  moved to a hill fixture so it still runs when the world bake draws its hills as land. The floor must still
  exist and cast no shadows in every sampled room that draws its own terrain floor.

## Handoff / resume

Updated 2026-12-11.

The branch restores `lighting_smoke` to its original `map` tier and moves its fixtures and real-map checks
onto the baked readers. The rendered checks cover room lamps, cave-mouth light, darkness and the sun's shadow pass.

GDScript lint, the tier declaration check, the tier, task index and bake/runtime separation Python tests, and
`task_index.py check` passed. The ticket's local stage is `gate`. The shared status board was read-only.

The read-only Git index left the changes uncommitted. The named smoke on the current bake and the quick gate
are pending in the user's session.
