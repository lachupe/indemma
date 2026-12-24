---
id: "PERF.214"
kind: "perf"
status: "open"
priority: "P0"
area: "perf"
renamed_from: []
owner: "Shader"
verification: {"measurement": "Intel instructions and compile seconds of the one floor shader against main's three; before/after pictures of every floor kind, border, road, shore and weather"}
topic_plan: "self"
fast_check: "shader_compile_smoke, warm_kinds_smoke, room_materials_smoke"
deep_check: "cold every-place tour; cold start on the Intel laptop"
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"]
stage: "in-progress"
branch: "perf/214-repair-1224"
worktree: "mume3d-floor-pictures"
assignment: {"session": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "name": "Shader", "machine": "archalpha", "worktree": "mume3d-floor-pictures", "branch": "perf/214-repair-1224", "started": "2026-12-24T01:44:47Z"}
---

# PERF.214 — The room floor from prepared pictures: one small floor shader, everything fixed worked out offline
## Goal and scope

Request: the user, 2026-12-23, verbatim, to the session "Shader": "THIS one was the whole goal to move out" (the room floor); "Land ALL of
improvements this kind!"; "And refine NOW how to freaking split, reduce in code, reduce in complexity, simplify, move calculations to
OFFLINE."; and, quoting that session's summary back: "The ground shader is far too big, and almost everything it calculates could be prepared
offline. Well, do it then, this is prio 0".
Outcome: one small floor shader. (1) Floor materials are prepared pictures (PERF.181 rock, PERF.193 the rest; no bake). (2) What lies where in a
room (material pair and share, road, wear, grime, shore distance, flow, bank) is a small picture per room, made in the bake. (3) Water leaves the
floor: the water surface shader draws it. (4) terrain_water, terrain_bottom and the old calculating code are deleted; no switch, no fallback.
Live stay: moving water, weather cover (snow, frost, ice, wet), what follows the camera (stone depth near it), presets.
Floors that are built but never shown (5,729 of 11,313 by reading) are neither baked nor built, once proven in a running game.
Depends on: PERF.181, PERF.193, PERF.194; one named bake batch of the coordinator.
Constraints: ADR 0465 (at most 16 texture inputs); docs/contracts/bake-rules.md stays true; no main-thread pause; the same look except where a
material's picture replaces its calculation.

Fact and owner: the floor's place facts move from terrain_body.gdshaderinc to the bake; rows in docs/contracts/facts.json with the change.

## Acceptance

- Instructions and compile time (Intel, offline) of the floor shader before and after, beside main's 50,651 / 45,339 / 26,218 on the split.
- One floor shader is left; the parts above are gone from the source.
- Before/after pictures of a room of every floor kind, border, road, shore and weather, looked at by the Shaders lead.
- Size of the new pictures on disk and in memory; time the bake step adds.
- A cold start on the user's Intel laptop, before and after.

## Validation

Fast: shader_compile_smoke, warm_kinds_smoke, room_materials_smoke, the bake step's Python tests. Deep: the pictures, the bake, the cold every-place
tour.

## Decisions and evidence

- 2026-12-23: plan `<storage>/topics/shaders-1221/floor-offline-plan.md`, numbers `<storage>/topics/shaders-1221/floor-offline/design.md`.
- No look by the user before landing: "Land ALL of improvements this kind!" (2026-12-23); the lead still checks the pictures.

## Handoff / resume

Updated: 2026-12-23 22:45 CET
Implemented: nothing on main; prototype in work.
Next action: finish the prototype's numbers, then the bake step.
Blockers / unverified: the bake batch is not named yet.

## Note 2026-12-23

The user, 2026-12-23, to the session Shader: "Write a plan, split it into sonnet subsession, verify their work".
