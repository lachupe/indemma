---
id: "FIX.1927"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1927 — Wall pieces laid by rule sink into bulging cave rock (forge hood 8618, shackles 9241)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Cause (study of 2026-12-26)

Rule-placed wall pieces take one depth for all heights (prop_slots.gd wall_slot(), cave_room_field.gd on_wall()); only exact hand rows are measured against the rock (map_props.gd stand_off()). Up to 146 pieces in 113 rooms. Study: storage/topics/goblin-shape/round-1226/41-picture-faults-REPORT.md (arch), pictures shots/nb1226.

## Note 2026-12-27

Reworked after review: the sideways search asks the planner's own seat rules (HungSeat.stands_beside). Measured over 12060 pieces of the cave rooms: 289 move, none lost, heights over the floor unchanged, over 0.4 m in the rock 110 -> 3 of those moved, 12 stay as laid for want of a free seat. Room 558's way out is free. Gate and second review run.

## Note 2026-12-27

Moved to the laptop. fix/wall-pieces-rock-1927-1227 @ 147a51aefb: gate, prop smokes and review passed; only the before/after pictures are to be looked at (job cave-pictures-1227), then hand over. No bake.

## Note 2026-12-27

2026-12-27: PLEASE LAND sent for fix/wall-pieces-rock-1927-1227 @ 147a51aefb, client only, landing gate passed, review LAND (wall_piece_rock_smoke). 13 before and after views looked at, good. Topic now run by the laptop House kit session (the user, 27 Dec).

## Landed 2026-12-27

Fix 147a51aefb2c56f93690ad6b52b3eb1e603e1187 is on main (package r050e, bake 8e37c15069). Not yet seen in the game: look at the forge hood in 8618 and the shackles in 9241.

## Correction 2026-12-27

The 13 before and after views were looked at before the landing and were good. What is still open is only a look at 8618 and 9241 in the landed build.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
