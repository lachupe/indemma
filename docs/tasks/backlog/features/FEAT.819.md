---
id: "FEAT.819"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Only matching complete fields update character state, other traffic survives"}
topic_plan: "self"
fast_check: "C++ fixtures for split markers, ANSI, spoofed speech, unknown values and interrupted answers"
deep_check: "Exercise embedded core and frontend with a mixed pulse, disconnect and late reply"
review: {"reviewer": "reviewlibs", "model": "Codex high", "day": "2026-12-27", "sha": "indemma-libs:23db448eaef5", "verdict": "land", "check": ["indemma-libs:TestCommandRunner", "indemma-libs:TestMumeCore"], "source": "<storage>/readings/indemma-info/review-libs.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "marked"]
stage: "handed-over"
branch: "fix/2093-stat@526ff3af5f3999fed2b8e8aac7dba7e2888c481d"
worktree: "mume3d-2091"
stage_note: "indemma-libs branch on dc37f2b. Rented CTest passed 7/7, see storage/readings/indemma-info/ctest-526ff3af.log, Qt6.4 compiler preinclude proxy.h. Pushed, pending native rebuild and pin."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-2091", "branch": "fix/2093-stat@526ff3af5f3999fed2b8e8aac7dba7e2888c481d", "started": "2026-12-27T16:12:53Z"}
---

# FEAT.819 — Correlate formatted info replies with unique markers in the shared core

## Goal and scope

User, 2026-12-27

> Use info trick witk markers for us!

Add a versioned marked character read to the existing shared C++ command runner. Keep normal info, MMXP and MMAB. No automatic changes to game width.

## Acceptance

- Use a fresh ASCII token per send, exact boundaries and a bounded format. Reject unrelated or stale markers and partial or malformed results. Handle ANSI, wrapping, missing vitals and ordinary traffic without losing player text.
- Carry typed citizenship %c, war fame %K, played hours %P, bonuses and vital pairs in the protocol for FEAT.816. Never equate citizenship with welcome locations. Only valid replies from the active request may change state.
- Keep existing character reads and older frontends working. No additional combat command.

## Validation

CommandRunner, QuietCapture and MMapper.Input.Reply. Exercise TestCommandRunner and TestMumeCore. See checks above.

## Decisions and evidence

WebCockpit stage 77 measured wrapping at 97 columns despite accepting width 500. The server maximum is unverified. Keep NAWS. [Measurements](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/docs/stages/77-character-pane.md#L911)

## Handoff / resume

Source comparison and refinement, 2026-12-27.

## Evidence from refinement, 2026-12-27

[MUME width help](https://mume.org/help/change_width) distinguishes fixed width, terminal and a ceiling. One column is reserved. The documented syntax gives no numeric maximum. No width setting is changed. [MUME info format](https://mume.org/help/info_format) confirms %c is a citizen list, %K war fame and %P hours played. These are separate from welcome prose and session duration.

## Independent review 2026-12-27 · indemma-libs:23db448eaef5 · reviewlibs

- reviewer: reviewlibs
- model: Codex high
- day: 2026-12-27
- sha: indemma-libs:23db448eaef5
- verdict: land
- check: indemma-libs:TestCommandRunner, indemma-libs:TestMumeCore
- source: <storage>/readings/indemma-info/review-libs.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Note 2026-12-27

Combined local core feat/819-820-protocol @ 5bc51487dc1a1dc4370412424b51f66657c24213 passed 7/7 CTests in storage/readings/indemma-info/combined.log. Pair with feat/816-character. No live or packaged check. Standalone GUI and exact script offsets remain outside this embedded pass.
