---
id: "FIX.1663"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"measurement": "deck-end faults held in count_bands.json, before and after"}
topic_plan: "self"
fast_check: "test_ground_ways"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
stage: "in-progress"
branch: "fix/1663-moved-bridge-floor-1224"
worktree: "mume3d-bf-1663"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1663", "branch": "fix/1663-moved-bridge-floor-1224", "started": "2026-12-24T16:35:34Z"}
---

# FIX.1663 — A plank bridge moved by hand under another bridge keeps its old floor: 12833 stands 3.3 and 4.3 over its two banks
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: A bridge room a hand moved to another storey takes its floor from its own banks, so its way neither jumps up nor down.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 12833 On a Plank Bridge meets 12832 and 12834 with the steps the bridge rules allow; the deck of 12637 leaves the walker room.
- The other deck-end pairs held in data/count_bands.json are each looked at and named: same cause or another.
- Every room whose floor changes is counted.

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

## Found 2026-12-24 (FIX.1577)

12833 On a Plank Bridge between 12832 (west) and 12834 (east), under bridge 12637. World floors: 12833 7.881, 12832 4.577, 12834 3.610, so the path jumps up 3.3 and down 4.3, and the deck of 12637 hangs 1.21 over the walker. Cause, by reading: the hand move A008 (shift [0,5,-1]) put the three rooms in the storey under 12637; the banks follow their stack, 12833 keeps its entry in heights.json fixed (floor 3.2812, kind bridge). Written by the bake's bridge floors, read at bake/land/settle.py:233, ends measured by deck_ends() (343). data/count_bands.json holds both pairs as known deck-end faults; 9 such pairs on the map, the others not looked at. Proposed, not built: a bridge room that a hand shift put under another deck takes its floor from its two banks. First look at the other 7 held pairs: one rule may serve them. Needs a bake. Evidence: storage/topics/bugfixing-1223/b6-1577-findings.md.

## Note 2026-12-24

Decided 2026-12-24 by the Bugfixing session from the rooms' words: hand move A008 stays; 12832, 12833 and 12834 belong between the river 12826 (water 0.988) and the deck of 12637 (4.488), the planks a few feet over the water. The first try (54a0c5581d, a fixed deck takes its storey's height) is dropped: review HOLD, the planks would lie under their banks and under the river.

## Note 2026-12-24

Parked 2026-12-24. No mechanism keeps a hand height for a storey room or a fixed bridge deck: bake/land/hand.py hand_floors() (224-228) refuses them, seat_storeys() (story.py:1019) overwrites the floor with the lowest room above minus 4.6, and the surface is made (world_bake.py:403) before any write-back. Wanted floors: 12833 about 1.7, banks 12832 and 12834 between 0.988 and 1.7, stairs up to 12636 (4.577) and 12638 (3.610). The way in: a stated floor owned by story.py, skipped by seat_storeys(), written to fixed and the rooms row before the surface, planes/tile_documents.py:240 traced first, tested through story_finish(). Worth building when a second place needs a height for a storey room. Also seen: 21924 (fixed 11.344, rooms row 13.943, the row is the walkable one). The tried general rule (54a0c5581d) was wrong and its branch is deleted. Evidence: <storage>/topics/bugfixing-1223/b6-1663-findings.md, review-1663.md.
