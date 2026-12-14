---
id: "FIX.1031"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "507480c1040f 2026-12-11"
stage: "shots"
branch: "fix/1031-codex"
stage_note: "landed 2026-12-11, test-only: python3 tools/verify_tickets.py prove FIX.1031 (no pictures)"
prove_by: "layout_pipeline_smoke,place_people_smoke,test_statement_intent.py"
---

# FIX.1031 — The layout loader's reference copy in its test is out of step: no place_people meta, and no room reads as a bridge deck
## Goal and scope

The test that holds the layout loader to a reference copy no longer compares like with like.

Found by layout_pipeline_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `the loader and the reference copy set the same catalogue metas: [.., place_people, cave_shells] vs [.., cave_shells]`
- `the map has bridges set at their banks`
- `the fingerprints of the two are equal`

3 checks red on the new bake (solo).

Real fault or stale test: A stale test after the edges port and the people lane; no fault of the game is shown.

Suspected cause (from the sources, not proven): the test keeps a reference copy of LayoutPipeline.load(); the loader now sets the place_people meta (tools/found_gd/rooms/place_people.gd) and the copy does not; no room reads as a bridge deck in the laid layout any more (decks are baked rows, grounds `dk`), so the deck sample is empty.

Related: PERF.58 (the same test's memory).

The registry lists `room.deck` under `MapPresentation.deck_over_water()` and `bridge.deck_end` under
`bake/settle.py:deck_ends`. The client reads the baked deck link and abutting banks through
`GroundHeight.deck_over()` and `GroundHeight.abutting()`. See `tools/facts.py who deck`.

## Acceptance

- layout_pipeline_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).

## Validation

Run `layout_pipeline_smoke` by name with the map and its current bake. The restored tier is `map own`.
The user reserved the smoke run and excluded Godot, the quick gate and any bake from this branch's work.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.
- The test originally guarded parity with the explorer's load order. Commit `3c993c099c` added catalogue meta equality
  to catch a missed baked-way marker. Commit `5d454a32eb` moved runtime loading to baked layout rows.
  The hand-written load sequence duplicated the pipeline and had to track each loader change. Its read-success assertion
  exercised that duplicate. The smoke checks successful loads through the real pipeline and baked-map reader.
- The meta-list equality became a direct assertion of the baked-way marker, the behavior FIX.909 needed.
  The people metadata is a cache populated on demand, and `place_people_smoke` covers the people record and its consumers.
  Catalogue layout ownership is checked directly after commit. Land attachment is checked against whether the surface fits the loaded map.
- Room count and stale-edit and dead-position parity are covered by byte equality of the serial and parallel loader results.
  That comparison also covers the layout, elevation and surface versions and every room's ground-under height.
- The copied spaces and seeded room sample were checks for equivalent placement. Matching the pipeline's fingerprint across
  repeat, serial and parallel loads and relayouts covers every room and space at the fingerprint's precision, including frames,
  cells, transforms, floors and rises. Its SHA-256 and identity-rename checks still run. The duplicate assertion on the
  same second result was combined with repeat-load fingerprint equality. The old vertical-room sample now requires the second
  load to prepare seating for spaces entered up or down, and commit must use it.
- The old deck sample used build-time deck classification and compared the two copies' bank lists. The test now discovers deck rooms
  from the client's `dk` links and requires valid deck targets and a nonempty bank sample. Each recorded bank must be a baked room
  beside the deck on the recorded side. The walkable-step rule remains covered by `tests/test_statement_intent.py`.
- Commit `ec4f103d8d` parked the smoke from `map own`. The header and generated tier entry are back to `map own`.

## Handoff / resume

Updated 2026-12-11.

The local changes remove the reference loader, assert the real loader's contracts and check deck and bank rows through the baked-map
reader. Git refused to stage the files because the worktree index is read-only, so the changes are uncommitted.

`python3 tools/tiers.py --write`, `python3 tools/tiers.py --check`, `python3 tools/task_index.py check` and `git diff --check`
passed. The task checker reported seven older record violations and deferred generated views to landing. A read-only Python
inspection of the available bake confirmed that the deck links resolve and their recorded banks are on the corresponding sides.
The smoke and its GDScript parsing remain unverified. Resume by running the smoke by name with the current baked map.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (507480c104 2026-12-11 layout_pipeline_smoke checks the loader's own rules, with no hand copy); not re-verified by picture.
