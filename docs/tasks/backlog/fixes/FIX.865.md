---
id: "FIX.865"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "c1d92c8de33b 2026-12-04"
stage: "shots"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.865 on a main checkout with a Godot slot"
prove_by: "badges_smoke"
---

# FIX.865 — Ride (R) cannot be clicked right after leading a horse: it waits for a mount the client already knows
## Goal and scope

The user, 2026-12-04, live: "I cannot click on R (ride) right after leading a horse. It does workd to send just ride
though". ModeLetters.command_of("R") sent `ride` only with a mount the client knew (has_mount(): ridden since login,
or its moves in Char.Vitals); a horse just led is neither, so R stayed disabled.

Fact and owner: what the R cell sends: src/runtime/hud/mode_letters.gd:command_of().

## Acceptance

- Not riding, R always sends `ride` (MUME answers where there is no mount); dimmer where no mount is known.
- Riding, R sends `lead`; before MUME says whether the character rides, nothing.

## Validation

tests/badges_smoke.gd (riding()).

## Decisions and evidence

- The client does not guess whether a mount is at hand: MUME judges the command and says why it fails.

## Handoff / resume

Updated: 2026-12-04 CET
