---
id: "FIX.2269"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "Follow moving water north and east to grate"}
topic_plan: "self"
fast_check: "cave_stream_smoke"
deep_check: "Sample actual course, corners, room joins and climb clearance"
requests: []
dropped_requests: ["FIX.1652"]
review: {"reviewer": "streamlook", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "7aa05438a95c", "verdict": "land", "check": ["cave_stream_smoke"], "measured": "3045 samples on floor with 2252, 0.67 m bank to climb line", "remaining": "Check moving water and first load with discovered landing in next package with FIX.2252", "source": "storage/fornost-city29/stream-review.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "handed-over"
branch: "fix/fornost-stream-29@7aa05438a95c4fa452446d6fa5e4c2e425dc09a2"
worktree: "mume3d-fornost-stream"
stage_note: "Installed-shell Godot probe wet 204/204, 3852 unaffected. WorkerThreadPool exit warning on scratch probe only. Geometry incl 2252 discovery extension 3045/3045. Verify cold load and visible motion with FIX.2252 package."
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-stream", "branch": "fix/fornost-stream-29@7aa05438a95c4fa452446d6fa5e4c2e425dc09a2", "started": "2026-12-29T09:36:23Z"}
---

# FIX.2269 — Fornost — carry moving water through the two dry tunnels to the grate
## Goal and scope

User “Continue fixes. Water and garden next” and “And no water flowing” at 4020. Carry an ankle-deep moving stream from the foot of the inlet in 4018 north through 4019 and east to 4020’s grating in Fornost Erain only. Keep the 3852 waterfall and climb. No change to the pond basin (FIX.1652), the castle or the separate Minas Brethil river. This first step does not cut the waist-deep source pool floor.

## Acceptance

- Connected, moving shallow water in the low tunnels, north then east, following actual shell ground. Agree on the two seams. Dry clear margins including the landing. No hint of hidden exits, water through side rock, new exits or altered map terrain.
- One authored path shared between the water mesh and GroundField shallow query. Reuse existing water shader. No global terrain change, no effects in unrelated rooms. Register the fact and test movement direction, wet and dry points, boundaries and absent data. Preserve existing hidden door and climbing behaviour, including FIX.2252.
- A true deep pool in 4018 needs a separate bed change. Keep the inlet shallows in this pass.

## Validation

Capture rooms: 4018, 4019, 4020, 3852

Use cave_stream_smoke on synthetic legs, corner, dry bank and omitted course. Compare the drawn tunnel route against the field and the current frame at the grate. Check after package with FIX.2252.

## Decisions and evidence

The 18 December Fornost streets study lines 351–360 and current room descriptions specify this chain. See storage/fornost-city29/watertrace.md. Terrain substitutions damage the cave bed. Lead choice is a shallow course across the existing shell to keep routes intact. ADR 0496 keeps the castle separate.

## Handoff / resume

Pending implementation.

## Independent review 2026-12-29 · 6f76fcd1ec4f · streamlook

- reviewer: streamlook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 6f76fcd1ec4f
- verdict: land
- check: cave_stream_smoke
- measured: 3045 samples on floor with 2252, 0.67 m bank to climb line
- remaining: Check moving water and first load with discovered landing in next package with FIX.2252
- source: storage/fornost-city29/stream-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Request link 2026-12-29

FIX.1652 describes the pond basin below the cliff and is quoted as a boundary only. FIX.2269 checks the tunnels. Preserve 3852 as the dry control. (requests none. dropped FIX.1652, which held requests of its own that are not settled there)

## Independent review 2026-12-29 · ab1d0b84599d · streamlook

- reviewer: streamlook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: ab1d0b84599d
- verdict: land
- check: cave_stream_smoke
- measured: 3045 samples on floor with 2252, 0.67 m bank to climb line
- remaining: Check moving water and first load with discovered landing in next package with FIX.2252
- source: storage/fornost-city29/stream-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Independent review 2026-12-29 · 7aa05438a95c · streamlook

- reviewer: streamlook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 7aa05438a95c
- verdict: land
- check: cave_stream_smoke
- measured: 3045 samples on floor with 2252, 0.67 m bank to climb line
- remaining: Check moving water and first load with discovered landing in next package with FIX.2252
- source: storage/fornost-city29/stream-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851
