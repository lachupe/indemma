---
id: "FIX.2419"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A figure over the floor opening above an open flight stands on the step there; beside the opening it stands on the floor"}
topic_plan: "self"
fast_check: "stairs_in_sight_smoke"
deep_check: "landing gate"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "4ead44285b", "verdict": "land", "check": ["stairs_in_sight_smoke"], "source": "<storage>/topics/bugfixing-1230/review-343.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/stair-heights-1231@7c19da6d63"
worktree: "mume3d-bf-2377"
stage_note: "four smokes passed on arch; no landing gate, no review"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2377", "branch": "fix/stair-heights-1231@7c19da6d63", "started": "2026-12-31T09:39:09Z"}
---

# FIX.2419 — Figures crossing the open stair in the floor of 5424, 5425 and 95860 hover at floor height
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A figure over the floor opening above an open flight stands on the step there, and stays there when grounded again.
- Beside the opening it stands on the floor.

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

## Note 2026-12-30

Follow-up of FIX.2336, which opened the standing height only over cuts in cave rooms (CaveRoomField). FIX.2240 cuts the plain floors of 5424, 5425 and 95860 along the stair after the next bake; DrawnGround.in_room knows no cut there. A figure taking the stair follows it (walker); set spots keep off the run; only other figures or free steps crossing the opening would stand at the closed floor's height. Read from the code, not seen in the game.

## Note 2026-12-30

Also: after FIX.2418 (branch fix/2418-2381-cave-floor-cuts-1230 @ 7c87b89883) the rock under the flight 5424|5400 lies lower, so a figure standing on those steps (not one walking the way) sinks 0.21 on average, 0.43 at most. Smallest cure, from the code, not built: CaveRoomField.stand_at takes the higher of the patch's floor and the laid stair's faces (group PieceSurfaces.STAIR_MODELS).

## Independent review 2026-12-31 · 4ead44285b · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 4ead44285b
- verdict: land
- check: stairs_in_sight_smoke
- source: <storage>/topics/bugfixing-1230/review-343.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Tested 2026-12-31 (D2)

fix/stair-heights-1231 @ 7c19da6d63: stairs_in_sight_smoke 40, ground_field_smoke 387, face_opening_smoke 94, cave_open_floor_smoke 27 passed on arch; stairs test fails without the cure. Not run: landing gate, pictures, review.
