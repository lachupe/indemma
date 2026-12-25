---
id: "FIX.1693"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "bake track"
---

# FIX.1693 — Cobwebbed Tube 107061, up in the trees, stands on the ground below the room that climbs to it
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

## Note 2026-12-25

107061 is up in the trees by its text, but its terrain is TUNNEL and climbed_into_tree (bake/room_rules/room_facts/trees.py, twin tools/found_gd/rooms/room_facts.gd) goes from FOREST to FOREST only. After FIX.1692 107060 stands at 10.07 and 107061 at 7.62, so up leads 2.45 down. A rule 'up from a room up a tree is up the tree' adds 107061, 108066 and 17770, the last wrongly (a stone tower). Needs the GDScript twin, a new found.json and solver floors. aloft_decks reads down exits only and does not see the pair. Details: storage/bake-review-1221/checks/fix-1692-v2-1225.md.
