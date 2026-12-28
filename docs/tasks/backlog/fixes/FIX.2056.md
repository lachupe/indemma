---
id: "FIX.2056"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "last_teller_smoke: the old starter rule and #var tell are taken, a tell writes the variable again"}
topic_plan: "self"
fast_check: "tests/last_teller_smoke.gd"
deep_check: "tests/client_bindings_smoke.gd"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
landed: "e2576d2e9ef8 2026-12-27"
landed_work: "73c4e748f0ce"
review: {"reviewer": "reviewer-1227", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "73c4e748f0ce", "verdict": "land", "check": ["last_teller_smoke", "client_bindings_smoke"], "source": "<storage>/log-blank-lines-1227/review-tell-names.md", "topic": {}, "recorded_by": "1cb99d09-4418-5005-b37b-87790bdf2f35", "landed": "e2576d2e9ef8 2026-12-27"}
track: "Bugfixing"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2056 — Every tell prints that the tell variable is read-only: the old starter rule still sets it
## Goal and scope

Request: the user, 2026-12-27, map request db57e8228b8b4d222f61379e6b4074b1 (it is about the client, not the map): "What is this game's readonly on tell variable??" and the same day: "What is this build-in are not rebindable and now some variables are read only?"
Seen: each received tell prints `#var: $tell is the game's, read-only.` in red above it.
Cause: the starter core.txt shipped `#var tell=nobody` and `#action >tell ^$1 tells you=#var tell=$1` (2026-12-09 to 12-14, removed by 91001b94b6). FEAT.670 (1d0b164e35, 2026-12-19) made `$tell` and `$tellers` read-only, so that rule in a player's own file is refused on every tell.
Outcome: `$tell` and `$tellers` are no longer locked. The game writes `$tell` on each private tell; `#var tell=NAME` works like `#var target=NAME`, and the next tell writes it again. Read-only stays only under `$gmcp.` and `$map.`.

Fact and owner: `comm.tellers`; `CommandEngine.read_only` (src/runtime/hud/command_engine.gd)

## Acceptance

- With the old starter lines in a player's file, a received tell prints no error, and `$tell` is its sender.
- `#var tell=Gimli` is taken without a word; R then opens on Gimli; the next private tell replaces it.
- `#var tellers=A, B` is not refused either.
- `#var gmcp.x=1` and `#var map.x=1` are still refused.
- READ_ONLY_NAMES is gone; the manual, help and code no longer call `$tell` or `$tellers` read-only.
- No player file is rewritten.

## Validation

- check: last_teller_smoke
- check: client_bindings_smoke

## Decisions and evidence

- The user, 2026-11-28 (ADR 0162, now ADR 0481 point 7): "The read only values should all be under the $gmcp. Dont take \"free\" names". The lock on `$tell` was FEAT.670's own choice against that; ADR 0483 point 16 is corrected.
- Request picture: <keep>/finds/request-pictures/FIX.2056.webp

## Handoff / resume

Next action: Sonnet worker in worktree mume3d-tell-names, branch feat/tell-names-1227, before FEAT.822.

## Independent review 2026-12-27 · b30a82178790 · reviewer-1227

- reviewer: reviewer-1227
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: b30a82178790
- verdict: land
- check: last_teller_smoke, client_bindings_smoke
- source: <storage>/log-blank-lines-1227/review-tell-names.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## Independent review 2026-12-27 · 73c4e748f0ce · reviewer-1227

- reviewer: reviewer-1227
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 73c4e748f0ce
- verdict: land
- check: last_teller_smoke, client_bindings_smoke
- source: <storage>/log-blank-lines-1227/review-tell-names.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
