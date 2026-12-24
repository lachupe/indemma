---
id: "FIX.1498"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "long_frames_smoke passes: no room the window held and went on wanting is built again"}
topic_plan: "self"
fast_check: "long_frames_smoke"
deep_check: "tools/quick_gate.sh --landing with long_frames_smoke added"
requests: ["FEAT.718"]
landed: "30c69bac4475 2026-12-24"
landed_work: "b25f4462c689"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Opus worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["room_ladder_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "30c69bac4475 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1498 — A room the window still wants is built again while walking (long_frames_smoke red)
## Goal and scope

Request: found on 2026-12-22 by the landing gate of FEAT.718, which ran `long_frames_smoke` because the review of that ticket asked for it.
Outcome: while the player walks through a place, a room that is built, held and still wanted is not built a second time.
Excluded: a rebuild counted in `rebuilt_for_sides_rooms` (its side changed), which the check already allows, and loosening the check.
Constraints: AGENTS.md "No quick fixes": find why the room is built again. Do not raise a limit.

Fact and owner: none new; `wants_build()` in `src/runtime/world/map_window.gd` decides whether a room is built

## Acceptance

- `long_frames_smoke` passes its check "no room the window held and went on wanting was built again".
- Its other checks still pass.

## Validation

`long_frames_smoke`

## Decisions and evidence

Both runs on the test machine, one failed check of 22 in each, the rooms differ between the two commits (one run each):
- 9c78b588ca (main 4d94045b67 and one deleted Python script): 104170, 117896, 117897, 117908, 117226, 117141.
- 9bb3d5e71c (2026-12-21, before FEAT.718): 117562, 117573, 117575, 118012, 117159, 117160. So the fault is older than the shared route finder.
Logs: `<storage>/tmp/manual/mume3d-fix718/FIX.718/indemma-gate-3065321` and `<storage>/tmp/manual/mume3d-fix718-base/general/indemma-gate-421479`.
The smoke is in no fixed gate list, so nobody saw it turn red; the commit that broke it is not known.
The base run also prints four engine errors, `p_bone_transform_array[i].get_type() != Variant::TRANSFORM3D`; whether they are related is not known.

## Handoff / resume

Updated: 2026-12-22
Implemented: nothing
Next action: log why each named room goes stale outside `rebuilt_for_sides_rooms`, then bisect if that does not show it
Blockers / unverified: cause unknown; heavy runs on the test machine wait for the end of the 13:00 bake

## Note 2026-12-23

Order agreed with Performance 2026-12-23: lands after PERF.212 (perf/idle-scans-1223), main merged before the gate, with wall_idle, land_idle and filler_idle smokes; before PERF.206. The fix corrects the count of side rebuilds, it does not make them fewer.

## Independent review 2026-12-23 · 30c69bac4475 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 30c69bac4475
- verdict: land
- check: room_ladder_smoke
- source: <storage>/topics/bugfixing-1223/review-1498.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: room_ladder_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
