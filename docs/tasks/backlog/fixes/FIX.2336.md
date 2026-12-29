---
id: "FIX.2336"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"scenario": "With the secret found, a figure crossing the cut in 5400 and 109557 stands on the ramp; unfound it stands on the whole floor"}
topic_plan: "self"
fast_check: "a smoke for DrawnGround.in_room over a known cut"
deep_check: "pictures of a figure on the open cut in 5400 and 109557 after the bake with MAPEDIT.1578"
requests: ["MAPEDIT.1578"]
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "fix/2336-cut-height-1229@c7cca4ea26fc54ba8becc6079fca5fe6640f0fe9"
worktree: "mume3d-last-mapedits-1229"
stage_note: "second review LAND; gate red on FIX.2232 only"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "fix/2336-cut-height-1229@c7cca4ea26fc54ba8becc6079fca5fe6640f0fe9", "started": "2026-12-29T16:00:51Z"}
---

# FIX.2336 — Figures crossing a found secret's floor cut hover at the closed floor's height
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With the way found, every figure and the player's free steps over the cut in 5400 and 109557 stand on the ramp.
- With the way not found, the standing height is that of the whole floor, so nothing gives the secret away.
- Standing heights in all other rooms stay as they are.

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

## Cause 2026-12-29

Found while building and reviewing MAPEDIT.1578. Standing height in a cave room is the closed floor (CaveRoomField.floor_at, baked); the cut's patch carries no heights. Hover up to about 3 in 5400 and 4.6 in 109557 (109557 has it already today). No set spot stands on a cut, and the player taking the way follows the ramp (walker.gd:898); other figures are lifted at each step (room_occupants.gd:1249, entity_view.gd:1012, drawn_ground.gd:12). Reviewer's smallest fix, not tried: DrawnGround.in_room gives the route's height inside a known cut, and Walker.on_drawn_ground (walker.gd:704) asks it for cave rooms. Reports: storage/mapedits-1229/review-1578.md and work-1578.md.

## Review 2026-12-29

Independent review of 958fb72b5a: FIX FIRST. The upper room 109557 is not covered (its patch is keyed 109560:up); about 28 other rooms would change; the rows are gone over each frame; the player's height changes in the whole room. Back in work with a narrower rule: only walked flights, only over the opening. storage/mapedits-1229/review-2336.md

## Second review 2026-12-29

c7cca4ea26: LAND, on condition that cave_open_floor_smoke passes; it passed in the landing gate at this SHA. Only 109557 changes today, 5400 after the bake with MAPEDIT.1578. Gate red on props_smoke only (FIX.2232). Look at in the game: figures and free steps on the ramp of 109557, the moment of the find, 5400 after the bake. Not covered: 13415 up to 13414, a walked flight between two storeys, keeps today's height. storage/mapedits-1229/review-2336b.md
