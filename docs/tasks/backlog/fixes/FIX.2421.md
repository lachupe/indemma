---
id: "FIX.2421"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The five smokes pass on main, each red explained as a fault of the game or a stale test"}
topic_plan: "self"
fast_check: "door_words_smoke way_markers_smoke edge_kinds_smoke unclaimed_strips_smoke quiet_room_smoke"
deep_check: "landing gate"
landed: "9a70735520aa 2026-12-30"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "mume-bc"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["door_words_smoke", "way_markers_smoke", "edge_kinds_smoke", "quiet_room_smoke", "unclaimed_strips_smoke"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "9a70735520aa 2026-12-30", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2421 — Five smokes are red on main: barred leaf not hung, no lid over a found way down, cave mouth's kit, unused strip, inventory read
## Goal and scope

Request: found by Bugfixing on 2026-12-30 while comparing a branch with main; not reported by a player.
Outcome: the five smokes pass on main; a fault of the game is cured in the game, a stale test is corrected with its reason.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- door_words, way_markers, edge_kinds, unclaimed_strips and quiet_room smokes pass on main.
- For each red the change that caused it is named, and whether the game or the test was wrong.
- No check, limit or ratchet is loosened.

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

## Found 2026-12-30 (Bugfixing)

Run on main 6e3ff35f04 on the rented machine (storage/rented/results/main-1230-161459-2677916), the same on fix/doors-bake-1230, no older ticket names them open. door_words_smoke: "hangs the barred leaf". way_markers_smoke: "found: 5's way down has its lid", "found, its lid lies there at once". edge_kinds_smoke: a rock kit with no doorway gives house_parts/hewn/gate where cavekit/gate-rock is expected; "w7a: a cave mouth's piece is the cave kit's". unclaimed_strips_smoke: "Unused strip draws as frame ground". quiet_room_smoke: the refresh's equipment and examine reads are out, use/eat/pour wait, wear during the read (the list differs a little from run to run: perhaps timing). stairs_smoke is FIX.2402's. To do: per smoke find the commit or change that turned it red, say whether the game or the test is wrong, cure at the cause; no check loosened.

## Independent review 2026-12-30 · 1622d181ccba · Opus reviewer a1da8298dc96295d8 (independent, read only)

- reviewer: Opus reviewer a1da8298dc96295d8 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 1622d181ccba
- verdict: land
- check: door_words_smoke, way_markers_smoke, edge_kinds_smoke, quiet_room_smoke, unclaimed_strips_smoke
- source: storage/topics/bugfixing-1230/review-307.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-30

The five are green except stairs_smoke, red for new places (run scratch-bf-check-main-1230-1230-230914-2068675 on main dd87acf460, 2026-12-30): 101440 stairs up (top 3.47, far end 2.30) and 105225 winding up (top 5.53, far end 4.60).

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: door_words_smoke, way_markers_smoke, edge_kinds_smoke, quiet_room_smoke, unclaimed_strips_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
