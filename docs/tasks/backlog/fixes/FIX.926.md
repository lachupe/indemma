---
id: "FIX.926"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.926 — Exits with several targets pair on the first target, not the one that leads back (12 of 62; 6919 up)
Area: exit pairing (`src/shared/rooms/edge_ways.gd`, the pairing of a face with its partner; Python readers that take `to[0]`)
Depends on: none
Owner: unassigned
Branch / worktree: records/exits-1205 (this record only)

## Goal and scope

Found by the exits audit (storage `exits-audit/FINDINGS.md`) and Fable's review (storage `exits-audit/FABLE-REVIEW.md`), on the user's word, 2026-12-05: "There seem to be muptiple issues with the exits reading, and thus also with baking. doors, connections. Please, do a 1 to 1 comparison". The map parsers lose nothing (30,035 rooms, 85,939 exits, 0 differences); the faults are in the rules that make one edge from two faces.

An exit with several targets (62 in the map) is paired on its first target (the lowest id); in 12 of them another target is the one whose exit leads back. Example: Sinister-looking Cave 6919 up -> [6923, 119854]: the bake makes a one-way climb into Dark Dip (6923) and leaves the real partner 119854:down bent (the user's MAPEDIT.1360 and 1362 are in that cave).
Fix at the source: a face pairs with the target whose exit leads back, else the first; one rule, a contract test.

## Acceptance

- Every several-target exit with a target leading back is paired with it (contract test: 0 left).
- 6919:up pairs with 119854:down.

## Validation

The contract test; tools/quick_gate.sh; an edge bake compared with today's (only the named sides change).

## Decisions and evidence

- 2026-12-05, coordinator: filed as a clear bug (no user decision needed); starts after Cities' doorfit (P0) lands, which touches the same edge files.

## Handoff / resume

Updated: 2026-12-05 (local time)
Commit: text only (this record)
Implemented: nothing
Validation: none
Next action: the pairing function and its readers; the test over the map's 62
Blockers / unverified: none
