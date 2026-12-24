---
id: "FEAT.744"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "C++ libraries and sync: finish and land"
verification: {"scenario": "A client that asks gets MUME's bytes both ways, equal to what the stand-in sent, with no pass phrase in them"}
topic_plan: "self"
fast_check: "tests/inspector_smoke.gd"
deep_check: "tools/play_server.py check"
implementers: ["930ca363-2328-486c-9f19-35345df82498", "C++ libraries and sync", "C++ libraries and sync: finish and land"]
review: {"reviewer": "independent indemma-reviewer", "model": "Claude Opus 5.6", "day": "2026-12-23", "sha": "3985ae8e6c2a", "verdict": "land", "check": ["inspector_smoke", "mumecore_godot_smoke", "test_play_server.py", "indemma-libs:TestMumeCore"], "source": "storage/reviews/FEAT.744-2026-12-23.md", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
stage: "baking"
branch: "feat/mume-wire-1223"
worktree: "mume3d-wire"
stage_note: "package nb1225"
assignment: {"session": "930ca363-2328-486c-9f19-35345df82498", "name": "C++ libraries and sync: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-wire", "branch": "feat/mume-wire-1223", "started": "2026-12-23T19:33:16Z"}
---

# FEAT.744 — MUME's bytes as they come, over the connection to the running game and in test sessions
## Goal and scope

The user, 2026-12-23: "you need some access to the direct mume link data, as it comes and without client interference. And sometimes with
client interference. How did you solve this?" and "How would you add the additional flow? Clients connect using telnet, would it go over gmcp
for example? Would it be byte exact?" Then, on the plan answered to it (GMCP `Indemma.Wire`, base64, exact but for masked secrets, copied after
decompression, the same form in test sessions): "Build it".

A client connected to the running game can ask for MUME's bytes in both directions as they pass, before the client reads them, and test
sessions keep the same exact form, so the two can be compared. FEAT.737 gives the packages after MMapper's core and the terminal's text.

Not included: a game connected to a separate MMapper (its bytes are that program's; the client says so); sending raw bytes to MUME.
Decision: ADR 0534, amended. Two repositories: indemma-libs first (`MumeCore::keepFromMud`, `takeFromMud`), then Indemma.

Fact and owner: client.inspector, `src/runtime/app/game_hands.gd:GameHands`

## Acceptance

- `flow mume` tells MUME's bytes both ways as GMCP `Indemma.Wire`, `flow all` with the client's packages in order; a client that asks for neither gets neither.
- Put together by their `at`, the pieces are what MUME sent, byte for byte: telnet, GMCP, broken UTF-8 and NUL included, compression undone.
- No pass phrase and no account name is in a piece, the login the core sends by itself included; such a piece is marked and keeps its place and size.
- `#inspect story`, `#inspect wire` and a saved moment hold them.
- A test session keeps its own exact bytes, and the stand-in's equal those the game reports, with compression on.
- Nothing is copied while nothing records.

## Validation

- `tests/inspector_smoke.gd`, `tests/mumecore_godot_smoke.gd`, `tests/client_port_smoke.gd`, `tests/architecture_smoke.gd`, `tests/test_play_server.py`
- indemma-libs: `TestMumeCore`, `TestNetRobust`
- Deep: `tools/play_server.py check` (whole-session, its step `exact`) on the test machine. Never on the edit machine.

## Independent review 2026-12-23 · 3985ae8e6c2a · independent indemma-reviewer

- reviewer: independent indemma-reviewer
- model: Claude Opus 5.6
- day: 2026-12-23
- sha: 3985ae8e6c2a
- verdict: land
- check: inspector_smoke, mumecore_godot_smoke, test_play_server.py, indemma-libs:TestMumeCore
- remaining: nothing of the acceptance; two rare findings are FIX.1611
- source: storage/reviews/FEAT.744-2026-12-23.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Independent review 2026-12-23 · 3985ae8e6c2a · independent indemma-reviewer

- reviewer: independent indemma-reviewer
- model: Claude Opus 5.6
- day: 2026-12-23
- sha: 3985ae8e6c2a
- verdict: land
- check: inspector_smoke, mumecore_godot_smoke, test_play_server.py, indemma-libs:TestMumeCore
- source: storage/reviews/FEAT.744-2026-12-23.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
