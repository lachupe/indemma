---
id: "FIX.1895"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1895 — Water runs uphill where no flow fact says which way it goes, the stream at 118794 by 5.9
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

## Count and cause, 2026-12-26 (kept bake 20261226-023043, read only)

Fault: the map's water climbs along its course. 'The water never rises downstream' holds on the 989 FLOW pairs (0 rise by more than 0.3, before the plane solve and after). 1265 of 2258 water exit pairs have no flow fact; there every pass reads the higher room as upstream (bank_levels(): orig[n] <= orig[k]; step_rivers(): level[b] > level[a]), so a rise that is already there is never seen. Count, a lower bound that needs no direction (water rooms within 0.3 as one stretch, with 2 or more water neighbours outside it, all higher by more than 0.3): 61 stretches in the final levels, 48 with no flow fact, 18 climbing out by more than 1. Some may be real ends of water. 57 stand at entry to the plane solve, 3 are made after it, 1 is deepened by it. The stream of 118771: by the words it runs 118770, 118771, 118772, 118797, 118795, 118794, 118798, 118819, 118820, 118787. Levels entering the plane solve: 27.59 25.19 22.80 20.39 20.39 22.98 18.19 17.88 17.88 16.64 (already climbs 2.6 at 118794). Final: 118797 and 118795 are 17.05, so it climbs 5.9. step_rivers() put 118797 0.1 under its land neighbour 118814 (solved floor 17.16), took 118795 along as joined at the same level, and left 118794 as 'upstream' because it was higher.
