---
id: "FIX.1560"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "83be8706abf1 2026-12-23"
review: {"reviewer": "fresh subagent abdcd6af206f05160", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "3dbdd711d156", "verdict": "land", "check": ["start_ladder_smoke", "start_pick_smoke", "launcher_graphics_smoke", "warmup_default_smoke"], "remaining": "tools/lib/surface_rises.gd WAIT_MOST_MS still a flat 420 s; no laptop start of this code yet", "source": "review hand-back in the session of 2026-12-23, re-judged at the tip", "topic": {}, "recorded_by": "1f10acee-1e61-4d44-8c73-c32b8deb5c17", "landed": "83be8706abf1 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1560 — The shader warm-up stays on: only the launcher turns it off
## Goal and scope

Request: the user, 2026-12-23: "Why is shader warm-up again off? Can we make sure this setting is MORE sticky. It is crucial that this happens before play. When do we drop it? Lets NOT drop it, only offer it as an option to turn off in the launcher"
Outcome: the shader warm-up runs before every play on Mobile and Forward+. Only the launcher's row turns it off.
Evidence: the laptop's 12:12:01 start ended in the warm-up (its log stops at 12:12:06 with no quit line; crash or kill, not known). The 12:30 start
took the safe start's "no shader warm-up" and stored `warm_up="off"`, which every later start kept.
Exclusions: `--warm-up=on|off` stays for one run (tools, tests). Compatibility has no such pass.
Constraints: ADR 0536 (revises 0478 items 14 and 15).

Fact and owner: `start.stage_record` (StartLadder.decide), `start.graphics` (GraphicsSettings), `start.pick` (StartPick.pick)

## Acceptance

- A start after one that stopped in the warm-up runs the warm-up again with the same settings; a second in a row takes Minimum, Mobile, Compatibility, the warm-up on.
- No adapter row, preset or in-game window turns it off; an off an older version stored no longer counts.
- The launcher's Off is kept over later starts and presets.

## Validation

Fast: tests/start_ladder_smoke.gd, tests/start_pick_smoke.gd, tests/launcher_graphics_smoke.gd, tests/warmup_default_smoke.gd, tests/graphics_settings_smoke.gd.
Deep: one start on the laptop that logs warm-up=on.

## Decisions and evidence

- The user's words say "only": the Radeon Pro 5300M row (FIX.996) and the processor rows lose their `off` too. FIX.996's logs put the crash
  in the land bake's first draw, after the compiling, but the tester's working combination had the warm-up off among three changes; not tried since.
- The retry before safer graphics is this session's: without it one killed start would drop the player to Minimum.
- 2026-12-23, laptop, 13:29 start at 0206afb274: warm-up on, 0 errors (FIX.1555 holds at render scale 0.7), cut by the flat cap at 144 of 287 kinds.
  One batch with the terrain and terrain_land kinds ran into the 120 s wait and memory rose from 6.4 to 15.4 GB; why those compile so slowly is not looked at.
- Remaining: `tools/lib/surface_rises.gd` WAIT_MOST_MS still counts a flat 420 s, so `perf_tour.sh --rises` can end red on a cold laptop.
- 2026-12-23, the user, asked whether the fix lands before the slow shader compile is found (the Performance session advised holding it, since a cold start can load longer without the flat cap): "Land it now".

## Independent review 2026-12-23 · 3dbdd711d156 · fresh subagent abdcd6af206f05160

- reviewer: fresh subagent abdcd6af206f05160
- model: Claude Sonnet
- day: 2026-12-23
- sha: 3dbdd711d156
- verdict: land
- check: start_ladder_smoke, start_pick_smoke, launcher_graphics_smoke, warmup_default_smoke
- remaining: tools/lib/surface_rises.gd WAIT_MOST_MS still a flat 420 s; no laptop start of this code yet
- source: review hand-back in the session of 2026-12-23, re-judged at the tip
- recorded_by: 1f10acee-1e61-4d44-8c73-c32b8deb5c17

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
