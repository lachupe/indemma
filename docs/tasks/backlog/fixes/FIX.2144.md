---
id: "FIX.2144"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the listed sides draw by their near words"}
topic_plan: "self"
fast_check: "test_side_compose.py, red first"
deep_check: "landing gate"
track: "Bugfixing"
stage: "handed-over"
branch: "fix/bugs-bake-1231"
worktree: "mume3d-bf-words"
stage_note: "In the bake bundle fix/bugs-bake-1231 @ 4cc8ce6879, gate passed, review LAND; waits for the 13:00 bake of 31 December."
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-words", "branch": "fix/bugs-bake-1231", "started": "2026-12-31T02:29:01Z"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "b98db4e664", "verdict": "land", "check": ["test_side_compose.py", "test_coarse_bodies.py"], "source": "<storage>/topics/bugfixing-1230/review-333.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2144 — A hedge or wall named as far off is drawn on the room's own side, and 'eastward' is not read as a side
## Goal and scope

Request: found by the author and the reviewer of FIX.2057 on 28 Dec (review 94).
Outcome: the hedge and wall readers drop a far-off clause as the railing and fence readers do since FIX.2057, by rule and not by a room list; eastward, northwards and the like name a side.
Depends on: FIX.2057 landed
Constraints: look words are never dropped from the data; exits decide passage, readings the view.

Fact and owner: the side sentences of a room, side_sentences(); find the row with `tools/facts.py who`.

## Acceptance

- The 9 hedge sides and 40 wall sides listed in storage/topics/bugfixing-1224b/2057-findings.md are each judged by their words; those named only as far off draw no hedge or wall on the room's side.
- 14415 north keeps its town wall: its words say 'not far to the north are the walls'.
- 10539 east reads its 'eastward' as the east side.
- A count of changed sides over the whole map, before and after.

## Validation

Tests in test_side_compose.py, red first; the count over the map; pictures of three changed sides after the bake.

## Decisions and evidence

A blanket ELSEWHERE is wrong for walls (see 14415). List and method: storage/topics/bugfixing-1224b/2057-findings.md, 'Readers that never use ELSEWHERE'; storage/topics/bugfixing-1224b/review-independent-94.md.

## Handoff / resume

Updated: 2026-12-28 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: pick up after FIX.2057 has landed
Blockers / unverified: none

## Independent review 2026-12-31 · 72c80daff2 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 72c80daff2
- verdict: land
- check: test_side_compose.py, test_coarse_bodies.py
- source: <storage>/topics/bugfixing-1230/review-324.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · b98db4e664 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: b98db4e664
- verdict: land
- check: test_side_compose.py, test_coarse_bodies.py
- source: <storage>/topics/bugfixing-1230/review-333.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
