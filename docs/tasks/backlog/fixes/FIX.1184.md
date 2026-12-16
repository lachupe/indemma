---
id: "FIX.1184"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "1724e36f4539 2026-12-16"
stage: "live"
stage_note: "Coordinator \u00b7 identify builder with ticket_review.py attribute FIX.1184 --session=ID \u00b7 Coordinator \u00b7 blocked \u00b7 set a verification method and pass condition with task_index.py route"
---

# FIX.1184 — Pre-bake sync rejects a package whose map seed edit awaits its bake
## Goal and scope

Request: the coordinator's finding, 2026-12-16 (board handover 5ebe066b00bb, question 0ac090749f4b): package bake1216a
failed in its sync phase, before its bake. fix/928-door-faces-1216 edits the map seed (data/map/rooms, 12 files); the
kept data/world/world.json still names the old map's sha256, so `tools/store.sh check` (tools/store_check.py, the
world's map_sha256 against seed_digest) reports NOT OK and tools/sync_checkout.sh stops the package.
Outcome: a landing package whose branches change the map seed reaches its bake; the bake then records the new map.
The store check keeps catching a world that is really stale outside a package awaiting its bake. Not a skip flag,
a retry or a loosened check: the check must know that the seed change is the package's own, still to be baked.
Depends on: none
Constraints: ADR 0265 (Indemma owns the map seed), ADR 0140 (one builder, the package's bake is the release),
FEAT.326/FIX.1074 (resume phases).

Fact and owner: the world-matches-seed check in tools/store_check.py (`tools/facts.py who store_check`); the package
phase order in tools/land_package.sh.

## Acceptance

- A package with a seed edit passes the sync phase and bakes; after the bake the store check is OK on the new seed.
- A checkout whose world does not match its seed outside such a package still fails the store check.

## Validation

A Python test that builds a seed change pending its bake and one stale world, and checks both verdicts.
Live: `tools/land_package.sh --resume` on a package with a seed edit reaches its bake.

## Decisions and evidence

- Logs: `<storage>/packages/bake1216a/sync.log`, failed-phase `sync`.

## Handoff / resume

Updated: 2026-12-16 CET
Next action: give to a worker.
