---
id: "FIX.2468"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2468 — Wall owners know town walls, open-air buildings, planned houses and rooms outside town frames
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

## Scope

Follows FIX.2463; source: House Kit New's list of 31 December 2026, message a6338db197a3, reports <storage>/topics/bree-check-1231/{world,lorien,vale,dol-guldur}/REPORT.md. Measured on the world of the bake1231b bake (45f5fd1905): 1154 judged sides, 268 without an owner. 1. A town's own outer wall is an owner (26 sides, 24 in Tharbad). 2. A room that is itself built under the open sky is its own class, reported apart and never called right by the rule: the face says cause building, built, by the room itself (about 121 sides). A garden or terrace walled by a hand style falls in the same class, so its walls stay a finding. 3. The planned houses of data/house_kit/street_plots.json are owners on the side they stand on (11499 east, 11523 west, 11527 east). 4. Sides that rest on the town ground alone are their own class (42). 5. The census also counts built sides of rooms outside town frames (2916), as a report, not as a ratchet. No wall is opened, removed or moved by this ticket; the laid pieces stay the same. Not here: hand rows and planned houses in the cities (House Kit New); room_town.gd street_plot() dropping a planned house silently.

## Validation

Test only: tests/test_wall_owners.py (one case per new class), the census on one world before and after (every side keeps its place in the count, none disappears), and a lay in memory of Rivendell, Tharbad and the Grey Havens with 0 pieces changed.
