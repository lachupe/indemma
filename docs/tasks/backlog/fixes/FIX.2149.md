---
id: "FIX.2149"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2149 — Delete the small town drawing (SmallTown): no place uses it since Bree has its own miniature model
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

The renamed smoke, structure_dial_smoke, test_socket_bed.py, test_overlay_check.py; one picture pair at 117097 east.

## Decisions and evidence

- 2026-12-28: found by the laptop's bugfix session: the second half of small_town_smoke always skips with "the bake at hand draws no
  settlement". Traced here: data/overlays/gems_hand.json holds no `settlement` row on main 6bd69ee953; only tests/fixtures do.
- Before the work: ask House kit whether any planned town still wants this drawing (FEAT.739 is theirs).

## Handoff / resume

Next action: ask House kit, then delete.
Blockers / unverified: none
