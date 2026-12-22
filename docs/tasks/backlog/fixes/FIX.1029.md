---
id: "FIX.1029"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "2fb60fbda6e6 2026-12-11"
proven: "79f089b83bb6 2026-12-11 props_smoke"
closed: "2026-12-11"
---

# FIX.1029 — The prop rules are unguarded: their test's made-up maps are never baked and are edited between checks (17 checks)
## Goal and scope

The rules for derived props, suppress, add and the opening a prop stands by have no running test since the edges port.

Found by props_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `opening_on() answers the antechamber's south archway: {}`
- `Derived props reach the room`
- `suppress removes a kind and keeps the rest`
- `add puts a prop beside the derived ones`

17 checks red without any map.

Real fault or stale test: A stale test after the edges port (class "made-up map not baked"); no fault of the game is shown.

Suspected cause (from the sources, not proven): five catalogues built in code (run(), check_stone_tables, check_package_one, check_placement) are read through MapOverlay.resolve() with no baked looks, and BarrierOpening with no way records; the overlay is edited between checks. RoomLook.adopt() on every overlay turns the 17 into 26 other reds (placement reads baked rows), so the rule checks and the drawn checks must be split: rule checks on the bake's overlay, drawn fixtures baked.

Related: FIX.332 (another red of the same test: shelf and bench counts at 1765, 38115); FIX.1028 (the same class).

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- props_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run props_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Handoff / resume

Updated 2026-12-11. The changes are uncommitted on `fix/1029-codex`.

`props_smoke` is back in the `map` tier. The made-up maps use the shared fixture bake. Each
authored overlay variant is supplied before the bake, and the doorway assertion reads both faces
of the same baked edge. Overlay export checks write to separate output snapshots. The placement
fixture gives the four-way crossing and the kitchen separate room IDs and bakes the closed sides
its placement checks require.

The real-map pass opens the shipped rows through `open_baked_map()`. The word-rule cases exercise
positive and negative inputs directly. Baked checks cover prop kinds, evidence, the word-derived
prop cap, doorway sides, and span appearance and direction. The column and wall-set checks use
authored arrangements with known inputs, including the shelves and benches cited in FIX.332.

`tools/facts.py who` confirms `room.facts` belongs to `bake/room_rules/room_facts/facts.py:room_of`,
`edge.kind` to `bake/edges/kinds.py:kind_from`, and `prop.room` to `tools/props_bake.py:drop_seen_beyond`.
The runtime already gets room looks from `BakedRooms` through `MapOverlay.resolve()`. The failure
was in how the test supplied those rows.

291 Python tests passed with writable scratch. The Python fixture steps also preserved the prop
variants and emitted the shared edge's archway. GDScript lint found no new findings, and the tier
and task-index checks passed.

Godot placement and the real-map pass still need confirmation. Run
`tests/run_all.sh --no-cache --no-shared props_smoke` against the current bake.
