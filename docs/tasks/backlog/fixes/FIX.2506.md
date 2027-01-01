---
id: "FIX.2506"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "c257659947be 2027-01-01"
implementers: ["Bugfixing"]
review: {"reviewer": "independent reviewer of review 387", "model": "Fable", "day": "2027-01-01", "sha": "4a366ed1dc", "verdict": "land", "check": ["test_shared_split.py", "test_quick_gate_cache.py"], "remaining": "Review 387 passes the Python part only and held the engine part at 436ce5d1da until it ran; the windowed quit with memory perturbed was not tried.", "source": "<storage>/topics/bugfixing-1230/review-387.md", "landed": "c257659947be 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Review 387 passes the Python part only and held the engine part at 436ce5d1da until it ran; the windowed quit with memory perturbed was not tried.; a review of what landed (7 commit(s) with changes after the judged 4a366ed1dc)"
---

# FIX.2506 — A headless engine crashes while it closes after passed checks, and the shared test runner blames the next check in the list
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2027-01-01

Found 1 Jan 2027 while sorting the map reds of 0.6.3 (FIX.2502). In the map run on main 7905a77fa8 the shared process passed face_rows_smoke, asked for its restart (memory over 9000 MB) and dumped core while closing (31 Dec 19:02, exit 134). tests/shared_split.py (lines 100-112) then failed the next check in the list, bridge_deck_rooms_smoke, which had not run; alone on the same commit it passes. Two parts. (1) The runner: a process that dies after its last check ended, or after it asked for a restart, must be named as a crash at closing of the check before it, and the checks not yet run must be run again, not failed. The crash itself stays red, under its true name. (2) The crash: main thread, pthread_mutex_lock called from the engine at binary offsets 0x53824f, 0x44c0705, 0xb5a98, 0x4229f90; three other cores of the night (settled_drape_smoke and a probe in a House kit worktree, 1 Jan 00:22 to 00:45) show the same top frames, so that smoke may reproduce it. Not known: which object is freed too early, and whether the game with a window can crash the same way on quitting. FIX.118, FIX.251 and FIX.2257 are earlier crashes of this kind, all closed. Acceptance: a test of shared_split with such a log names the right check and runs the rest; the crash has a named cause, cured or recorded as an engine fault; quitting the windowed game tried with memory perturbed.

## Note 2027-01-01

1 Jan 2027, three more: 10:41 (mume3d-bf-2368) and 11:15:12, 11:15:53 (feat/939-model-is-floor-0101 @ 5fd6824485, shared lists ending with gems_schema_smoke and room_tiles_smoke). All checks passed first, then SIGABRT after a fault in pthread_mutex_lock at close, the same top frames in all three (coredumpctl 2485090, 3364261, 3367363).

## Independent review 2027-01-01 · 4a366ed1dc · independent reviewer of review 387

- reviewer: independent reviewer of review 387
- model: Fable
- day: 2027-01-01
- sha: 4a366ed1dc
- verdict: land
- check: test_shared_split.py, test_quick_gate_cache.py
- remaining: Review 387 passes the Python part only and held the engine part at 436ce5d1da until it ran; the windowed quit with memory perturbed was not tried.
- source: <storage>/topics/bugfixing-1230/review-387.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
