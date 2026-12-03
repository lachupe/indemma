---
id: "FIX.854"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "tools (coordinator)"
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
Commit: none
Implemented: nothing
Validation: none
Next action: build the fix with the tools test
Blockers / unverified: none
