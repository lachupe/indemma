---
id: "FIX.2475"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From 13375 and 13380 the banks lie at the rooms' own level with no dark gap; ground_field_smoke passes on bake1231b's world"}
topic_plan: "self"
fast_check: "bank_storey_smoke, ground_field_smoke"
deep_check: "town_hillside_smoke, storeys_below_smoke, upper_storey_town_smoke, graded_hall_smoke"
closed: "2026-12-31"
superseded_by: "FIX.2474"
---

# FIX.2475 — Ost-in-Edhil: the ground round an open upper room is drawn at the lowest storey, 9 m too low
## Goal and scope

Request: the user, 2026-12-31 16:05, asked whether bake1231b may land with ground_field_smoke postponed to a new ticket and whether the fault may be fixed on its own branch: "Land, continue, work on it".
Outcome: the ground round an upper open room lies at its own height; game code only, no bake.
Depends on: bake1231b (the test banks_match and the stream beds).
Constraints: a wall walk still cuts the land down to its town (FIX.71); banks and stated hillsides keep their level (FEAT.259, MAPEDIT.1567).

Fact and owner: window.storeys

## Acceptance

- From 13375 and 13380 the stream's banks are drawn at the rooms' own level, with no dark gap along the water's edge.
- ground_field_smoke finds the bank of 13375 drawn where the feet stand.
- A wall walk over a town still shows the town below it.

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

## Cause 2026-12-31

MapWindow.surround_storey() returned the town's lowest storey (-2) for a body on storey 0, so FrameLand.drawn_heights() pressed all land of storeys above it down to -9.05. Same code and storey facts on main before bake1231b. Rule of the fix: the land is not cut under the highest open ground (a room under the open sky the land takes its height from) at or below the body. By the baked files it also raises the ground in Valinor, the Old Castle (road and field on storey 1), the mountain alley 7808-7810 and Fornost's 3980; Rivendell, Tharbad and Lorien keep theirs. Pictures of the fault: storage/topics/edhil-1230/view13375-1231b.

## Superseded 2026-12-31 by FIX.2474

the same fault; the coordinator opened FIX.2474 first and postponed ground_field_smoke on it
