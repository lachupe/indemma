---
id: "BAKE.251"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.251 — Rocks on the south edge of 14866 stand in the long barn east of Outside a Woodhall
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

## Cause and proposal 2027-01-02

The user, 2027-01-02, to 'May the bake land with this one barn test failing, with a ticket to move the rocks in the next bake?': 'LAnd everything'. Since bake0102 nine rock fillers on 14866's closed south side stand at the north wall of the barn space:a-large-foyer-3 (east of 14881): four reach the wall, up to 1.10 m into it, a fifth touches the eave. No moved or smaller barn fits. Fix in the next bake: stage 7s keeps its fillers clear of the barn's measured roof edge; moving five rocks north by 0.13 to 1.65 m is enough in a replay of the generator. Do not drop the edge, move the door or edit side_pieces.bin by hand. Evidence: storage/topics/buildings-study-1231/three-tracks-0102/FOYER.md. Acceptance: tests.test_small_place_outsides is green on the new bake, without the test being changed for this barn.

## Update 2027-01-02

The coordinator, 15:33: the user chose one rerun of bake0102 from step 3l that also fixes this rock; the Bake session writes it. No postponement. Close this when the rerun leaves test_small_place_outsides green.

## Note 2027-01-02

Landed with bake0102 on main c625f2ff3c. tests.test_small_place_outsides passed there on 2027-01-02 (38 tests), the condition named above. Ready for proof and closing.
