---
id: "FIX.1918"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1918 — The land round a city falls to the river's level on every side, so a dark zigzag bank runs through the field north of Tharbad
## Goal and scope

Request: found with FIX.1774 (left furrow north of Tharbad).
Outcome: open country round an instance keeps the level of the open rooms it borders; low hidden rooms and water beds do not pull it down.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Only dry rooms open to the sky set the level of a frame's outer land; a cellar, a cave or a river or lake bed lies in its own hollow and never lowers the land on any side. A test holds this rule.
- North of Tharbad (space:tharbad) the field runs on level, without the dark zigzag step; the river keeps its cut and its banks inside and out.
- The far land's level follows the dry border; only the water's strip runs on at the water's level, with no dry sheet over a river or the sea.
- Every frame whose outer land changes is listed with old and new level; Dunland keeps its slope down to its low open rooms.
- Pictures before and after: Tharbad from above and from the north, dunland, moria, rivendell-2, ost-in-edhil, the-grey-havens, bree.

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

## Decisions and evidence

Left furrow of FIX.1774 (1774-findings.md): the north edge of space:tharbad's flat table; past the spread the land terraces from 0 to the frame's lowest level (-3.1, the river) on every side, also where no river is. No words name a ditch. The rule holds for every frame, so first count: how many frames, on which sides the frame's edge lies lower than the world's land beside it.
