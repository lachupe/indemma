---
id: "FIX.2093"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "An interrupted stat preserves known effects and wounds and passes through the interrupting score. A complete stat clears effects normally."}
topic_plan: "self"
fast_check: "indemma-libs:TestCharLines, indemma-libs:TestPager"
deep_check: "C++ simulated session"
stage: "handed-over"
branch: "fix/2093-stat@526ff3af5f3999fed2b8e8aac7dba7e2888c481d"
worktree: "mume3d-2091"
stage_note: "indemma-libs branch on dc37f2b. Rented CTest passed 7/7, see storage/readings/indemma-info/ctest-526ff3af.log, Qt6.4 compiler preinclude proxy.h. Pushed, pending native rebuild and pin."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-2091", "branch": "fix/2093-stat@526ff3af5f3999fed2b8e8aac7dba7e2888c481d", "started": "2026-12-27T16:12:52Z"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "statcore"]
review: {"reviewer": "libs-joint-review", "model": "Opus 5.6", "day": "2026-12-27", "sha": "indemma-libs:ffb844cb82ce", "verdict": "land", "check": ["indemma-libs:TestPager", "indemma-libs:TestCharLines"], "source": "<storage>/readings/libs-joint-1227/review.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
---

# FIX.2093 — Keep interrupted stat from erasing effects
## Goal and scope

Request from the player on 27 December, quoted below. Related work includes FEAT.819, FEAT.820.

## Acceptance

- An interrupted stat preserves known effects and wounds and passes through the interrupting score. A complete stat clears effects normally.

## Validation

indemma-libs:TestCharLines, indemma-libs:TestPager

## Decisions and evidence

The FIX.2066 log showed nearly nine minutes between movement counts. The last condition is an estimate when a count expires. Keep the existing automatic command gate and never send a command on behalf of another group member.

## Handoff / resume

indemma-libs fix/2093-stat @ 526ff3af5f39. Reviewed. Laptop CTest pending. Live verification remains outstanding.

## Note 2026-12-27

User “Ok, i observed stale hp in avatar window and the same actually got my group mate - him moves i think also stays alwas full in his avatar window.” “Please, get on this recommented topics. Ths seems critical” “May be align with laptop sessions!” Follow-up to FIX.2066, confirmed by its owner on board 2e4f98c2fdb8. Client batch includes joint 6bd7f906d4, FEAT.816/817 and its dependency FEAT.819/820 with FIX.2093 in indemma-libs. Cover partial reports, recovery, timing and interruption without a live character.

## Independent review 2026-12-27 · indemma-libs:997bf1ec22c5 · reviewstat

- reviewer: reviewstat
- model: Codex
- day: 2026-12-27
- sha: indemma-libs:997bf1ec22c5
- verdict: land
- check: indemma-libs:TestCharLines, indemma-libs:TestPager
- source: <storage>/readings/indemma-info/reviewstat.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · indemma-libs:ffb844cb82ce · libs-joint-review

- reviewer: libs-joint-review
- model: Opus 5.6
- day: 2026-12-27
- sha: indemma-libs:ffb844cb82ce
- verdict: land
- check: indemma-libs:TestPager, indemma-libs:TestCharLines
- source: <storage>/readings/libs-joint-1227/review.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
