---
id: "FIX.1340"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a headless client that reads models on demand finishes its start and logs in (tools/play_server.py check)"}
worker_size: "small"
topic_plan: "self"
fast_check: "room_tiles_smoke"
deep_check: "tools/play_server.py check"
landed: "e2b7f269a862 2026-12-22"
landed_work: "5f11c2decacd"
implementers: ["MUME Testing", "Play server", "f7d77709-2335-5778-a06a-3cdd0d7d5def"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "model": "claude-sonnet-5-6", "day": "2026-12-22", "sha": "5f11c2deca", "verdict": "land", "check": ["room_tiles_smoke", "kit_load_smoke"], "source": "report to session 930ca363 of 2026-12-22 on 5f11c2deca; earlier looks in <storage>/play-server/review/findings.md", "landed": "e2b7f269a862 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1340 — A start whose models are read on demand never ends: the room fill waits for a models step that was skipped, and Log in stays refused
## Goal and scope

Request: found 2026-12-21 while testing FEAT.707: a headless client stayed at "Preparing the world · 73 %" and refused Log in for good.
Outcome: a start that reads its models on demand finishes and offers Log in. A start that preloads them still waits for them.
Cause: RoomFill's two waits asked `KitLoad.is_ready()`, which only ModelPreload sets, and ModelPreload skips itself when models are read on demand (every headless run, and `INDEMMA_KIT_WARM=0`). Came in with ae9d1772a4 (2026-12-16).
Depends on: none
Constraints: with preloading on, no reader waits during play (FEAT.664)

Fact and owner: none in the registry; `KitLoad` alone says whether models are still awaited

## Acceptance

- With models read on demand, the room fill ends and Log in is offered.
- With models preloaded, the room fill still waits until they are ready.

## Validation

- `tests/room_tiles_smoke.gd`: the fill waits only for models that come.
- `tests/kit_load_smoke.gd`.
- `tools/play_server.py check` reaches the login with a headless client.

## Decisions and evidence

- `KitLoad.models_awaited()` replaces `is_ready()`, so no caller can wait for a step that will not run. A model preload with nothing listed now reports itself ready.

## Handoff / resume

Updated: 2026-12-21
Commit: branch `feat/707-play-server`, not handed over
Implemented: `kit_load.gd`, `room_fill.gd`, `model_preload.gd` and the tests
Validation: queued
Next action: read the results, gate, hand over
Blockers / unverified: the smokes have not run on the change yet

## Proof, 2026-12-22

room_tiles_smoke and kit_load_smoke passed on feat/707-play-server @ 2d2a797896 (main merged in). Fresh review: LAND. The third check, tools/play_server.py check with the real client, is queued.

## Hand-over, 2026-12-22

feat/707-play-server @ 5456c30309, main 4d94045b67 merged in, no bake. room_tiles_smoke and kit_load_smoke pass; tests.test_play_server and tests.test_status_play 40 pass; the plans whole-session (12 steps) and data-flow (10 steps) pass with the real client against the stand-in MUME, nobody present; fresh review: LAND after two looks. No single gate, by the coordinator's rule of the night. Open: the attended login and the look-only session on mume.org need the player.

## Independent review 2026-12-22 · 5f11c2deca · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- model: claude-sonnet-5-6
- day: 2026-12-22
- sha: 5f11c2deca
- verdict: land
- check: room_tiles_smoke, kit_load_smoke
- source: report to session 930ca363 of 2026-12-22 on 5f11c2deca; earlier looks in <storage>/play-server/review/findings.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
