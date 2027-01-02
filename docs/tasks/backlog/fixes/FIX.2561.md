---
id: "FIX.2561"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2561 — In a big crowd the death of a creature without a drawn figure still fells a living one of its name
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

## Facts 2027-01-02

Found in the independent review of FIX.2557; older than that fix. CombatStates.on_death() (src/runtime/world/combat_states.gd) asks RoomOccupants.dying_departure(name) and, when nobody by that name is departing, falls back to dir.figure(name). Case: a crowd larger than what is drawn, MUME sends Room.Chars.Remove 5 for a wolf that had no figure, then the death line 'A black wolf': the living, drawn wolf 3 falls. Not seen in a log. Direction: MUME always removes the dead before the line (all 19 logged pairs), so a listed creature of that name that has just left is the dead one even without a figure; then no figure falls. ShownPeople.was_listed keeps such a list for RoomChars. Acceptance: with the dead one not drawn, its living look-alike stays standing, and the kill still gives one notice.
