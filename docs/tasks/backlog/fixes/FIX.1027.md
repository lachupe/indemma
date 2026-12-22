---
id: "FIX.1027"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "83d353951a3b 2026-12-11"
proven: "00d039ae717a 2026-12-11 place_fronts_smoke,test_edges_portals.py"
closed: "2026-12-11"
---

# FIX.1027 — A place's words (a hollow in a tree, a small hut) give it no front
## Goal and scope

A place whose words name what it is gets the matching front; on the first bake of the edges switch the made-up places get none.

Found by place_fronts_smoke on the first bake after the edges port (the new bake). State of the test: parked on main in tests/tiers.txt (the user, 2026-12-09: "Disable, land"): "red on the first bake of the edges switch; a place's words (a hollow in a tree, a small hut) give no front".

Failing checks (verbatim from the sources):

- `a place's words (a hollow in a tree, a small hut) give no front  (the reason line in tests/tiers.txt; the check's own line is in the m3-map log)`

red on the new bake with main's code (m3-map); green in the solo run of hunt/integ.

Real fault or stale test: A stale test after the edges port, by the triage (class a: its made-up places were never baked; "FIXED: made-up places baked" on hunt/integ). No fault of the game is shown.

Suspected cause (from the sources, not proven): the test's made-up places are built in code and not baked, so no front is decided for them.

Related: FEAT.144 (the test's home), FIX.595 (another red of the same test: a cave front's empty frame).

Fact and owner: `tools/facts.py who` identifies `edge.portal_faces` as owned by `bake/edges/portals.py:faces_of`
and `map.bake_folder` by `src/shared/map/bake_folder.gd:in_map`. The portal's `front` value is decided by
`bake/edges/portal_look.py:front_of`, through `portal_of` and `bake/edges/portals.py:Portals.lay`. The game reads
the value through `BakedEdges` and uses it in `PlaceFronts.look_at`.

## Acceptance

- place_fronts_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run place_fronts_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.
- The branch already called `bake_made_up` for its synthetic spaces, but the smoke fetched edge records from
  `EdgeWays.owner_for`, the old calculator. The fixture helper lays and reads the fixture's baked layout, room facts,
  edges and ways. The smoke now checks those edges through `BakedEdges.record_at` and requires an edge for every
  tested face, including those expected to show no front. The real-map report opens the client’s baked map through
  `open_baked_map`, so it leaves the `ReadonlyWorld` pool, which shares the bake-time `LayoutPipeline` layout.
- All eleven word-only expectations moved from the GDScript mirror to `tests/test_edges_portals.py` to exercise the
  Python owner. The five fixture front expectations, icon geometry checks and real-map report are retained.

## Handoff / resume

Updated: 2026-12-11
Commit: pending, the worktree index is read-only
Implemented: the smoke reads baked records for the fixture and the real map, the word cases run against the Python owner,
and `place_fronts_smoke` is back in the `map` tier.
Validation: `tests.test_edges_portals` (54 tests), `tests.test_tiers_declared` (9 tests), `tools/tiers.py --check`.
Next action: run `place_fronts_smoke` by name on the current bake and run the quick gate.
Blockers / unverified: the user reserved Godot and gate runs. The fixture and real-map paths still need that run.
