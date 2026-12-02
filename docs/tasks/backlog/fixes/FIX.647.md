---
id: "FIX.647"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 rules_build_smoke"
---

# FIX.647 — A Small Water Cave: its stairwell head drawn standing in the Green River (rules_build_smoke, portal on water)
## Goal and scope

The cave entered by a way up from Drifting in the Green River (4745, WATER, (239, -66)) into Inside a Large Water Cave (19029; space:a-small-water-cave, found rule "displaced", look stairwell, icon cave, portal at (239.092, -65.915)) draws its stairwell head standing in the river. rules_build_smoke's "No portal model stands on water" lists it.

## Acceptance

- The way up from the river into the cave is drawn as a bank or water mouth (or no model), never a stairwell head standing in the water.
- rules_build_smoke lists no model on water for it; the KNOWN FIX.647 line and its entry in the smoke's known list are gone.

## Validation

Godot smoke `rules_build_smoke` (tests/run_all.sh --out=DIR rules_build_smoke): the KNOWN FIX.647 line gone, then the check made hard again (drop its entry from the smoke's known list, or restore the `check`).

## Decisions and evidence

Red on main at least since f59d87233 (old map adra-2026-09-20; the coordinator's smoke run, storage/tmp/smokes-main-1125) and on the new map (s1125s). Its found record and its edge portal (piece stairwell) are the same on both maps, as is the water there (39 wet points within 3 of the portal). Likely cause: the stairwell look is chosen for a way up out of a room of water, where the bank mouths (CaveMouth `bank`) would fit. Made report-only on 2026-11-25 (the user: exact checks that block landings become warnings).

## Handoff / resume

Updated: 2026-11-25 (Europe)
Commit: fix/map1125-gate (the check made report-only)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet; the check reports KNOWN FIX.647
Validation: none
Next action: find the cause and fix it
Blockers / unverified: none
