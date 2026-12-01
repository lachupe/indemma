---
id: "FIX.334"
kind: "fix"
status: "open"
priority: "P2"
area: "ground/props"
renamed_from: []
owner: "unassigned"
---

# FIX.334 — terrain_smoke: a prop tree stands 0.27 sunk since release 2026-11-01a
## Goal and scope

terrain_smoke fails on main: a prop tree stands 0.27 sunk. It broke at the release bake bba8c0b36 (2026-11-01a: landform
fixes and FEAT.126 props through stage 4b), by mume-95's bisect, 2026-11-01.

## Acceptance

- No prop stands sunk on the shipped land: fix where props take their height, for every prop, not this one tree.

## Validation

terrain_smoke on main's map tier.

## Decisions and evidence

Bisect by mume-95 on arch, 2026-11-01 (reported to mume-7f); filed by mume-7f.

## Handoff / resume

Updated: 2026-11-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce on main's map tier, then fix at the source
Blockers / unverified: none
