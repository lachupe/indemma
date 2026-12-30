---
id: "FIX.2418"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-7c"
verification: {"scenario": "The steps from 5424 up to 5400 show through 5424's east doorway once found; unfound nothing gives the way away"}
topic_plan: "self"
fast_check: "a test on the cave shell's floor over a stair's run"
deep_check: "pictures of 5424 east and 5400 west"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "mume-7c"]
stage: "in-progress"
branch: "fix/2418-2381-cave-floor-cuts-1230"
worktree: "mume3d-me-cavecut"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "mume-7c", "machine": "archalpha", "worktree": "mume3d-me-cavecut", "branch": "fix/2418-2381-cave-floor-cuts-1230", "started": "2026-12-30T14:50:16Z"}
---

# FIX.2418 — Rock of the cave passage 5400 hides most of the steps behind 5424's east door
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With the secret found and the door open, the steps from 5424 up to 5400 show through 5424's east doorway, as they do at 109560 north.
- With the secret not found, nothing in 5424 gives the way away.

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

Found with FIX.2240 (2026-12-30): with the secret found and the door open, the baked cave shell floor of 5400 lies over most of the treads, so from 5424 an orange rock ramp fills the doorway and only the stair's two side strips show. Picture: storage/topics/mapfix-1230/shots-2240-round2/f5424-east.png. Before FIX.2240 a dark panel hid it. Expected: the steps show through the doorway. 109560 north up to 109557 has the same make-up; its picture is in shots-2240-round3. Cause is in the cave shell bake, not in the stair code.

## Note 2026-12-30

Correction (pictures shots-2240-round3, f109560-north): 109560 north shows its steps well, so only 5424|5400 is bad. Start with the difference between the two.

## Note 2026-12-30

Review of c8f2608cad: FIX FIRST. The game lays the model way_rock_cut_steps there, sunk 0.25 at its foot, not steps(); with the 0.18 drop 55-65% of its treads stay buried (100% today). Builder resumed: depth from the model's own facts, test on the real stair. review-2418.md
