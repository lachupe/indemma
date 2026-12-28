---
id: "FIX.2219"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The columns meet the transverse rib centres in the same upward view."}
topic_plan: "self"
fast_check: "dwarven_hall_smoke"
deep_check: "Inspect Dum Khazdul upward and across both bays for aligned capitals, clear aisles and no gaps"
---

# FIX.2219 — Seat dwarven hall ribs directly on substantial column capitals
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

## User steering after vault verification

One general remark, last screenshot - we should align the columns and this ceiling blocks, columns should should be placed under the ceiling supports, this lines from left to right on the screenshot. Massive to massive, like your rendered images show Capture rooms: 97325, 97326 Continue FIX.2215 in the shared fitted kit outside Moria. Preserve exits, prop clearance and vault continuity. Check both axes and differing bay lengths. Before image storage/ered1228/vault2/vault-up.png.

## View

Capture rooms: 97325, 97326

## Acceptance

- The same upward shot shows each fitted free column centred on a transverse rib, with broad shafts and stepped stone capitals in bearing contact. Test the shared rule across both orientations without changing Moria or obstructing passages.
