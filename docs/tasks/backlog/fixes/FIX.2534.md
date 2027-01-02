---
id: "FIX.2534"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit Worker"
track: "House kit"
verification: {"scenario": "In rooms 79996-79999, 80000, 80002 and 80003 each column the words call black, basalt or sable is the dark stacked pillar, foot on the floor and head in the vault by measurement"}
topic_plan: "self"
fast_check: "headless column smoke: a single and a set column of a kit hall use the same stacked parts"
deep_check: "landing gate; whole-room look after the next package"
implementers: ["House Kit Worker", "eb7dd2b7-7266-4e57-be98-6f3921c7e01c"]
stage: "in-progress"
branch: "fix/weathertop-columns-0102"
worktree: "mume3d-hk-columns"
assignment: {"session": "eb7dd2b7-7266-4e57-be98-6f3921c7e01c", "name": "House Kit Worker", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-hk-columns", "branch": "fix/weathertop-columns-0102", "started": "2027-01-02T03:21:03Z"}
---

# FIX.2534 — Weathertop's Great Hall: its black basalt columns stand pale and stretched
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 79996, 79997, 79998, 79999, 80000, 80002 and 80003 every column the words call black, basalt or sable is the dark stacked pillar, its foot on the floor and its head in the vault by measurement.
- No shaft is stretched beyond the rounding of one shaft, whether the column is named alone or in a set.
- 80001, whose words name no column, gets none of its own.
- Halls whose words name no dark column keep the columns they have. The rooms the change reaches are listed on this ticket.
- No new use of the hewn wall kits, no new model, no paid call.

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

## Cause, 2027-01-02

Assigned by House Kit New (board d585a83afb4c). 80001's words and baked props hold no column; the pillar seen there belongs to a neighbour. A set of columns is stacked from the kit's foot, shaft and head (StandingSet); a single one goes through MapProps.fit_standing(), which takes own_pillar() only in a fitted dwarven hall (since 56a0915e99), so elsewhere reach_ceiling() stretches one 3.6 m model to the vault. No rule gives basalt a look. Proposed: a basalt look from the stock town_finish black-stone pillar parts, used by both paths. Waiting for House Kit New's answer on touching map_props.gd, standing_set.gd and prop_looks.gd (question 22d8331a9ce7). Open and not in scope: the hall's words mean four black pillars, each room draws its own.
