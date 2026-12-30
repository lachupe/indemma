---
id: "FIX.2416"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
closed: "2026-12-30"
superseded_by: "FIX.2360"
---

# FIX.2416 — Cerin Amroth room 21851 draws no tree of its own with kit trees on (props_smoke red)
## Goal and scope

Request: "And assign all map test failures to fixers" (the user, 2026-12-30).
Outcome: room 21851 draws its tree and props_smoke passes, or the reason it must not is recorded.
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

## Note 2026-12-30

Found by the FIX.2390 fixer (2026-12-30): props_smoke red, room 21851 draws no tree with kit trees on (26 of 27 in the 0.6.0 release log). Unverified suspect: the fits() refusal of the wider mallorn trunk, src/shared/rooms/terrain_placing.gd:208. Related open item in FIX.2360 (the reading's own tree prop still clears mallorns). Establish what the player sees first; a fix that changes bake inputs goes with a later bake.

## Note 2026-12-30

2026-12-30 cause: the flet keep-out (a943d715f8) removes room 21851's planted trees under flet 21931; the suspect fits() refusal is wrong. FIX.2360 (fix/flet-mallorns-1230 @ f8e4bc1b66) restores the mallorns with openings in the deck and waits for the user to see pictures. Covered there; recheck props_smoke after it lands. Not checked: the real game view.

## Superseded 2026-12-30 by FIX.2360

the same room and cause: the flet's keep-out removes the trees of 21851; FIX.2360 brings them back and names props_smoke as its check
