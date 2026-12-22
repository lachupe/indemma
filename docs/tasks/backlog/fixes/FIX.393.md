---
id: "FIX.393"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.393 — Packages skip the found refresh when only its exports change; S3.1's bake.aloft never reached the bake
## Goal and scope

`tools/land_package.sh` refreshed the found layer only when a package carried map edits (data/overlays, tools/place_by_hand).
A package that changes what the found layer EXPORTS (bake-input: `tools/found_gd/steps/bake_answer.gd`, `tools/found.gd`, its schema
`data/schemas/bake_answer.json`) baked on a found.json without the new export. On 2026-11-08 FEAT.67 P2.2 S3.1 added
found.json `bake.aloft` (d91f40a11); it landed with `land.sh --bake` (release.sh --no-found) and then in package s31-found
("found left alone: no map edits"), so the bake laid no canopy, and with the old per-room leaves deleted the rooms up a tree
on main had no leaves (2fe5e4e61, e07e9a0cd). Owned path: tools/land_package.sh step 5.

## Acceptance

- A package whose merged diff touches the found layer's exports refreshes found.json before the bake, as one with map edits does.
- S3.1's `bake.aloft` is in found.json on main and the bake lays the canopy (census `aloft` 0).

## Validation

bash -n tools/land_package.sh; the found refresh (tools/found_refresh.sh, authorised by the coordinator for this one landing,
2026-11-08 06:55) and land.sh --gate --bake of this branch; found.json `bake.aloft` non-empty; side census after the bake.

## Decisions and evidence

- The coordinator (found.json's one writer) authorised arch to run this refresh and asked for the script fix in the same branch.
- Logs: storage/p22-s31/land.log (2fe5e4e61, step 1 "left out (--no-found)"), storage/packages/s31-found/steps.log.

## Handoff / resume

Accepted 2026-11-09: the user looked at the gallery's "Fixes to confirm" (room 17190) and said "Gallery looks great".

Landed on main 0f2166a54 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin)
Commit: this branch, fix/found-exports-refresh
Implemented: land_package.sh step 5 also refreshes on export changes; found.json refreshed with bake.aloft.
Validation: see above.
Next action: none after the landing's census.
Blockers / unverified: none
