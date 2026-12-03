---
id: "FEAT.470"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.470 — ADR 0223 slice 5: a GDScript fuzz of the package decoder and the readers behind it
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

A GDScript fuzz of the package decoder (FIX.825) and the readers behind it: random names, shapes, types, sizes and
orders of packages, for a fixed number of rounds in the gate; no error, no crash, bounded memory.

## Acceptance

- The fuzz runs in the gate and finds nothing.

## Validation

the fuzz smoke itself.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.825
Blockers / unverified: none
