---
id: "FIX.825"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.825 — ADR 0223 slice 4: one validating decoder at MumeLink.receive_package; unknown packages counted and dropped, no permanent entries
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

One validating decoder at MumeLink.receive_package (audit path A): every package's name checked against Protocol's
known names and its body against its shape before any reader sees it; unknown names and bad bodies counted and dropped
with one log line per kind; no reader keeps a permanent entry for an unknown name (package_router.gd:108,
gmcp_values.gd:28 keep them today).

## Acceptance

- An unknown package or a malformed body reaches no reader and leaves nothing behind.

## Validation

protocol_smoke plus a decoder smoke with unknown and malformed packages.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.824
Blockers / unverified: none
