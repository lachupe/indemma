---
id: "FIX.2093"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "Live session bugs"
verification: {"scenario": "An interrupted stat preserves known effects and wounds and passes through the interrupting score. A complete stat clears effects normally."}
topic_plan: "self"
fast_check: "indemma-libs:TestCharLines, indemma-libs:TestPager"
deep_check: "C++ simulated session"
review: {"reviewer": "libs-joint-review", "model": "Opus 5.6", "day": "2026-12-27", "sha": "indemma-libs:ffb844cb82ce", "verdict": "land", "check": ["indemma-libs:TestPager", "indemma-libs:TestCharLines"], "source": "<storage>/readings/libs-joint-1227/review.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs", "statcore"]
stage: "handed-over"
branch: "land/libs-joint-1227b@2efeca16f3f01bc1441e11b0d816aa95bc4d09ea"
worktree: "mume3d"
stage_note: "In the joint indemma-libs branch, 39/39 library tests on the test machine, fresh non-Codex review LAND. Waits for libs main, native rebuild and pin."
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Live session bugs", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "land/libs-joint-1227b@2efeca16f3f01bc1441e11b0d816aa95bc4d09ea", "started": "2026-12-27T21:08:38Z"}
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
