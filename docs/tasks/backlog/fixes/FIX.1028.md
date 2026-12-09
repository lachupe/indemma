---
id: "FIX.1028"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Real fault or stale test: A stale test after the edges port (class "made-up map not baked"); no fault of the game is shown.

Suspected cause (from the sources, not proven): six catalogues built in code (run(), enclosure_checks, pocket_checks, mouth_checks, water_checks) and never baked: MapLighting.enter() and the lamps read BakedRooms rows and baked looks. The test also edits overlay.data between checks (an authored sky), so one bake_made_up() is not enough: each step needs its own bake, or the rule checks (SkyRule, a bake rule) need the bake's overlay (RoomLook.adopt) apart from the drawn ones.

Related: FIX.1029 (the same class).

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- lighting_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run lighting_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: port the test to the baked readers
Blockers / unverified: the suspected cause is the triage's reading, not proven
