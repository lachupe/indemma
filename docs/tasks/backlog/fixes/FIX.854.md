---
id: "FIX.854"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8708dc475845 2026-12-03"
proven: "0f0909cac46a 2026-12-03 test_landing.py"
closed: "2026-12-03"
---

# FIX.854 — facts.json conflicts on every parallel landing: a merge driver that merges facts rows by id (facts.py merge) inside land.sh
## Goal and scope

Parallel branches that each add a facts.json row conflict at landing (FIX.845 and FIX.847 on 2026-12-03, exit 3 twice; also where-things-are-decided.md). `facts.py merge` resolves it by row, but only by hand. land.sh and land_package.sh should call it the way they call `adr_index.py merge` for INDEX.md.

Fact and owner: none (tools)

## Acceptance

- Two branches adding different facts rows land one after the other with no manual merge.
- The same for the rows of docs/architecture/where-things-are-decided.md, if they are generated from facts.json.

## Validation

The tools test named above; quick_gate.

## Decisions and evidence

Filed by the coordinator, 2026-12-03; evidence: storage/jobs/land-845b.log.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/854-facts-merge
Implemented: land.sh finish_conflicted_merge() (used by the first merge and by the "main moved" re-merge) calls
`tools/facts.py merge` for a conflict in docs/contracts/facts.json or docs/architecture/where-things-are-decided.md,
as land_package.sh already did (FIX.800). The same row changed differently still stops with exit 3.
Validation: tests/test_landing.py test_fact_registry_rows_added_by_two_branches_are_merged (red before the fix),
test_the_same_fact_row_changed_differently_still_stops; quick_gate.
Next action: land
Blockers / unverified: none
