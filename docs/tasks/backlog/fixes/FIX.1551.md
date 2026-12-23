---
id: "FIX.1551"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1551 — Three baked walls miss their stretch by 1.1 to 1.6 cm (117677, 117725, 1699 north); room_windows_smoke names them until the cure is baked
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

## Note 2026-12-23

2026-12-23: measured on bake2's world: 117677 and 117725 1.07 cm, 1699:north 1.60 cm. The user, 11:16, asked whether bake2 may land with this red: 'Land now'. The test names the three on fix/bake2-three-walls-named-1223. Cure in the next bake: rooms.meet, one limit (b1e7e53236); it was counted for the two Bree pairs, NOT yet for 1699:north, so measure that wall there and take the three entries out.

## Note 2026-12-23

2026-12-23 11:33: the coordinator lands bake2 with the whole room_windows_smoke PARKED (fix/bake2-park-windows-1223 @ d965ddeafb, the user: 'Land anyway'). fix/bake2-three-walls-named-1223 @ 433a537d31 is not used. The next bake group moves the smoke back to the map tier, green on its world, and measures 1699:north.
