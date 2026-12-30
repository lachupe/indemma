---
id: "FEAT.923"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.923 — A corpse goes the moment MUME says it decays into dust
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

## Request 2026-12-30

The user, 2026-12-30, on corpses: "This is the corpse. Until it decays." With MAPEDIT.1794 a corpse is a thing of the room from the moment of death; it still goes only when the room is shown again. MUME says the end in plain words (kept logs, 17 times at least): "The corpse of an orc-soldier slowly decays into dust.", "The corpse of Mormaeg slowly decays into dust." Work: the shared library (indemma-libs mumetext, RoomEvent.cpp beside createdObjectLine) reads the line and says it as a Room.Event with the name; RoomContentsTracker takes the row off its own list (and should take in a corpse at a death, so that its list and MUME count alike); the game takes that corpse off RoomContents.objects and lets the body go; an open card on it closes. Of two with one name the oldest goes. What a corpse held lies on the ground afterwards: check in the logs whether MUME says so. Needs a new build of the library, no bake. Tests: a library test on these lines, a client smoke.
