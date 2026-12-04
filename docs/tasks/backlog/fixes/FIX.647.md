---
id: "FIX.647"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "272b8c6a953d 2026-12-02 rules_build_smoke"
landed: "eeb4383bc675 2026-12-04"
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

Updated: 2026-12-03 (Europe)
Commit: fix/cave-mouths-wide
Implemented: the cause of the stairwell went with FIX.636: 4745:up has the bake's bank row (north, sill 0.33) and the game draws
BankMouth's rock at the water on that side (look BANK; the room's way up draws nothing in the stream). What stayed red was the smoke's
rule: it let only an edge's `mouth` "bank" stand in water, and a way up has no edge on its bank side. The wet check now lets the bake's
rock at the water (CaveMouth.look_of() BANK, the word water_rock) stand there by its rule; the KNOWN FIX.647 entry is gone (check hard).
Validation: rules_build_smoke on the branch (storage/caves/wide-lane4/rb1): A Small Water Cave drawn look=bank, not on the wet list, no
KNOWN FIX.647 line. (The run is red on another model, space:house-1152 Shelter on water: a building front, not this ticket.)
Next action: none (pictures of 4745 with FIX.645's after the landing bake)
Blockers / unverified: none
