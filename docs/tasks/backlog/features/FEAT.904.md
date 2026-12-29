---
id: "FEAT.904"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"scenario": "views of the converted places and the 177 sides on the baked world"}
topic_plan: "self"
fast_check: "recount.py: 0 sides on wallkits"
deep_check: "walk into ten of the homes: roof off inside, door at the way"
implementers: ["House kit", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "feat/small-homes-1229"
worktree: "mume3d-small-homes"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-small-homes", "branch": "feat/small-homes-1229", "started": "2026-12-29T21:47:27Z"}
---

# FEAT.904 — Small houses: the last single homes, huts, ruins and low walls take our own kit
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The recount of the baked world shows 0 sides on an old wall model, low walls included.
- Every place in the four lists has a house of our kit or a written reason why not.
- In ten of the homes walked into, the door stands at the way and the roof is off inside.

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

## Note 2026-12-29

The user, 2026-12-29: "Pick up the smallest cases cases - simple houses, single places where the walls show up. Assign 5 workers to work on all of them." Five branches feat/small-{lowwalls,homes,farms,hobbit,walls}-1229 from edaa4de377; lists, brief and notes in storage/topics/small-houses-1229. Recount on the wide1229b world: 0 old wall sides, 177 low wall sides in 11 places; 152 simple buildings of one to four rooms without a house of our kit. Not in the lists: player homes drawn as legend homes, the old mine, natural trees, places the census calls hidden or without a building (about 150, next round).
