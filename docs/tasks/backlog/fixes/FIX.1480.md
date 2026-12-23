---
id: "FIX.1480"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-23"
superseded_by: "BAKE.158"
---

# FIX.1480 — A landing package holds the version of a map edit stated as applied, and one start's list never reaches another
## Goal and scope

Request: Orga (coordinator), 2026-12-22: findings S1 to S3 of the review of FIX.1479 (`land_package.sh --specs-applied`).
Outcome: the owner's statement holds for one version of a spec only, a refused start changes nothing, and no list is read by another start.
Constraints: FIX.1479. BAKE.158 replaces the statement by a check of the layer; its build removes `--specs-applied` and this list, so that not two ways stand side by side.

Fact and owner: no registry fact (landing tool); the owners are state_specs() and phase_specs() in tools/land_package.sh.

## Acceptance

- A stated spec in another version than the one stated stops the package before anything is applied, also on a resume and when two branches hold different versions.
- A stated spec without a complete receipt of its apply stops it too.
- A refused start leaves the kept list of the package before it.
- A list of another start of the same name is not used.

## Validation

test_land_package.py, test_place_by_hand.py

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch fix/specs-applied-2-1222
Next action: an independent review, then a landing after the 13:00 bake.
Blockers / unverified: no real package run; a receipt lists what was written, not the values

## Note 2026-12-23

2026-12-23, Tools sweep laptop: fix/specs-applied-2-1222 @ de55f11164 is not handed over for landing. BAKE.158 (c33611c25b, review LAND, contained in prep/bake2-1222) removes --specs-applied and its kept list, as the Constraints of this ticket foresee. Landing both would bring the removed option back. To do once that bake is on main: check that the option is gone, then supersede this ticket by BAKE.158. If BAKE.158 is dropped from the bake, this branch is wanted again; it merges clean on main 5152721b2c and still lacks its review.

## Note 2026-12-23

2026-12-23 00:29, Bake workers (72d053088f58): drop fix/specs-applied-2-1222; BAKE.158 replaces it and lands with prep/bake2-1222 (bfa1af6bb8). Supersede this ticket by BAKE.158 once that is on main.

## Note 2026-12-23

2026-12-23, Tools sweep laptop: handed over to the session Bake work handover (test machine, d869c508; message 375db700bc02) on the user's word: 'Handover 1480 to the new bake session'. It supersedes this ticket by BAKE.158 once bake2 is on main; the steps are in the notes above.

## Superseded 2026-12-23 by BAKE.158

BAKE.158 (c33611c25b) landed with bake2 as be9342e04f on 2026-12-23: the landing asks every changed map-edit file at once and the --specs-applied option is gone, so no list of files stated as applied can go stale
