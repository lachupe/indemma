---
id: "FIX.955"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.955 — A stray dark dot in the earthquake wave
## Goal and scope

A small dark dot shows inside the earthquake's ground wave in the FEAT.521 pictures. Find where it comes from (a
particle, a decal centre or the wave's shader at its origin) and remove its cause.

Fact and owner: fx.event_look (FxPlayer / FxShow earthquake look)

## Acceptance

- The earthquake wave draws no dark dot on Forward+, Mobile and Compatibility.

## Validation

Close picture of the wave on each renderer (fx_capture.gd); quick_gate.

Named checks: a new test: fx_earthquake_wave_smoke.gd (to be written by the fix: the earthquake wave draws no dark dot on Forward+, Mobile and Compatibility).

## Decisions and evidence

Seen in FEAT.521's pictures (<storage>/fx521/pictures), 2026-12-05.

## Handoff / resume

Updated: 2026-12-06 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce in fx_capture and find the dot's source
Blockers / unverified: none

## Capture

Room: unknown, ask the ticket's owner (the earthquake wave is seen in a close picture from fx_capture.gd).
