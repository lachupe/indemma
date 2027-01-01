---
id: "FIX.2525"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2525 — After a visit to the room behind, a hidden way's mouth stands in the hillside also for the room that hides it (87 sides, hidden_way_other_room_smoke)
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

## Note 2027-01-01

Found 1 Jan 2027 on the landing gate of fix/update-b-0101; the cause is on main since bake0101b (FIX.2069: the land of a hidden way is laid once the player knows it). The player has visited the room behind, whose own face shows the way openly, so DiscoveryPolicy.row_sighted() is true and the mouth is laid; seen then from the room that hides it, the side differs from before. Before bake0101b the notch stood there always, so the check could not see it. Nothing is given away to a player who has not been behind. To settle: either the mouth is right there and the check leaves out what the laid land changes, or the covering room keeps the plain hillside until the way is found from its own face (FIX.1936's rule). The package's gate did not run this check.
