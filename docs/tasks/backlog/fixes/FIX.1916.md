---
id: "FIX.1916"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1916 — The mannish wall pieces leave a thin see-through slit at their stepped joints (4641, 101109 south)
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

## Decisions and evidence

From the review of FIX.1893 (review-independent-1893.md, point 3): kit piece mannish/wall, slit at the stepped joints, seen beside ordinary bays too, so it marks no way. Belongs to the house kit.

## Likely the same cause

26 Dec (Bugfixing): FIX.1922 proved that the mannish panels have stones wound inside out; look at this one again once the turned models are in, before any other work.

## Orcish panels have it too, 2026-12-26

Found by the FIX.1909 session: at 113256 north a strip of sky shows beside the door because the stone of the orcish wall panels stops up to 0.19 short of the edge they are meant to fill. Same kind of fault as the mannish pieces of this ticket: count every wall kit, cure where the pieces are made or fitted, not per room. Not measured for other kits yet.

## Scope 2026-12-27

Taken by Bugfixing laptop: the wall pieces that stop short of the edge they should fill (orcish at 113256 north, up to 0.19), counted for every kit. The mannish slits are looked at again only with FIX.1922's turned models in (Bugfixing's branch fix/1922-wall-gaps-1226, not in main yet).
