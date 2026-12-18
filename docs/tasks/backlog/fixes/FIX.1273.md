---
id: "FIX.1273"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Instance between Old East Road (117072) and Sharp Bend in the Cobble Street (117086) has proper walls/enclosure instead of flat open void"}
topic_plan: "self"
fast_check: "Focused bake instance-wall rule test"
deep_check: "quick_gate.sh + bake + visual check"
---

# FIX.1273 — Open empty space and missing walls for instance between 117072 and 117086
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

## Player request
- Request `92bba6dff4f87b36ac776c6d45a89dbc` (2026-12-18T21:50:01.753Z, install `2d367134`), rooms: Old East Road (117072)
  > Also, totally open space to the north
- Request `9edba26202eb39a583edaff3c42e1447` (2026-12-18T21:50:26.692Z, install `2d367134`), rooms: Sharp Bend in the Cobble Street (117086)
  > and there, lacking walls for the instance soutj

## Request picture

- `<keep>/finds/request-pictures/92bba6dff4f87b36ac776c6d45a89dbc.webp` (Old East Road (117072))
- `<keep>/finds/request-pictures/9edba26202eb39a583edaff3c42e1447.webp` (Sharp Bend in the Cobble Street (117086))
