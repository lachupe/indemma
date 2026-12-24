---
id: "FEAT.660"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.660 — No code-built stand-in models left: every model made in code is pictured and judged; the good ones are kept, the rest are replaced by real models
## Goal and scope

Request: The user, 2026-12-17, adding to the unfinished topics: "And get rid of all (almost?) procedurally generated models. Wheby i recall being surprised that some of them looked great."
Outcome: every model the game makes in code (built wall and way pieces, generated archways and placeholders, code-built props, town and
palisade pieces ...) is listed and pictured; the user marks which look great and stay; the rest are replaced by real models, then their
code is deleted.
Depends on: FEAT.659 (one census of models), FEAT.633 (the house kit replaces building pieces), FEAT.143 and FEAT.151 (generated
archways and ruins first, Meshy after).
Constraints: the user decides which stay ("some of them looked great"); one drawer per place; no straight lines in nature.

Fact and owner: to name in refinement.

## Acceptance

- A list of every code-built model with where it is drawn and one picture each, on one page for the user.
- The user's verdict per model (keep / replace), recorded here.
- Each "replace" is drawn by a real model in all its places, and its building code is deleted.

## Validation

The list and pictures; the user's verdicts; pictures of the replaced places on the whole room.

## Decisions and evidence

- No earlier ticket for this (search 2026-12-17). Related: FEAT.143, FEAT.151, WallPieces' built looks, TownModel, PalisadeRing.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: the list of code-built models with a picture each
Blockers / unverified: none

## Refresh 2026-12-22

FEAT.682 (ruin models, landed 2026-12-20, unverified) already replaced a number of kinds built in code. Make the list from what the game still builds after it.

## Performance and looks, the user 2026-12-24

The user, 2026-12-24: 'When replacing such models, keep performance in mind. We need LODs, we need looks'. Every replacement records triangles near and far, instances and draw calls before and after, and has working distance levels.

## Count of 2026-12-24

Side pieces still drawn from code shapes: reed 16,307 (flat colour; textured lcplants_reed_clump_c is installed, 2,131 triangles, needs a light level), limb 538, post 329 (Bree 103), lintel 16; the stone wall 'block' 102,218 is FIX.1632. Code-built meshes under src/runtime not surveyed. storage/topics/untextured-models-1224/census.md.

## Note 2026-12-24

Reeds: the user, 2026-12-24: 'Align with vegetation session'. Proposed to Vegetation (FEAT.113) that it draws the border reeds with its own cattail model and distance levels; answer pending.

## Note 2026-12-24

Reeds: Vegetation takes the border reeds (board c24033ee20b5, 2026-12-24 10:17), own ticket and branch on feat/113-small-plants-b-1224. Graphics leaves reeds alone.

## Note 2026-12-24

Gate posts and beams (post 329, lintel 16): the user, 2026-12-24: 'Bree gates and beams - align with House kit session'. Proposed to House kit on the board: it chooses or makes the models, Graphics wires them with distance levels after FIX.1632. Answer awaited.
