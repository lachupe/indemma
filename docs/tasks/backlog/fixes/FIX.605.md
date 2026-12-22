---
id: "FIX.605"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6e76cb42b40c 2026-12-17"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "6e76cb42b4", "verdict": "land", "check": ["test_provenance_store.py"], "source": "<storage>/ticket-analysis-1216/oldbugs-9-review.md", "landed": "6e76cb42b40c 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# FIX.605 — Store files differ from asset-provenance.json hashes: 17 installed files (ruined wall kits and others) not pushed or not recorded
## Goal and scope

Found by the FIX.600 worker (2026-11-22): commit 8ea4a9da2 (11-19) reinstalled 9 models without their ground plate and
recorded their new sizes and hashes, but the props pack was never pushed to the store, so the store kept the plated
files and the stair models drew at the wrong scale (fixed in FIX.600 by reinstalling from keep/ and pushing the store).
The same check finds 17 more installed files whose hash differs from `asset-provenance.json` (the ruined wall kits and
others; the list is in FIX.600's Handoff). Each is either a store file not pushed after a recorded reinstall, or a
reinstall not recorded.
Also: make the class of bug impossible (Principle 1): a gate check that every recorded hash matches the store file
(or the landing refuses an install whose store push is missing).

## Acceptance

- Every installed file's store hash equals its asset-provenance.json hash.
- A rule check (quick gate or land.sh) refuses a mismatch.

## Validation

The check itself; the smokes of the affected kits (door_leaf_kits_smoke, wall kits).

## Decisions and evidence

FIX.600 Handoff (2026-11-22), branch fix/600-ways.

## Handoff / resume

Updated: 2026-12-17 CET (old bugs batch 9)
Commit: branch fix/605-provenance-store-1217
Implemented:
- `tools/store.sh provenance [--record]` (tools/store_check.py provenance_faults(), provenance_report(), record_provenance()):
  every file data/asset-provenance.json records is judged by its installed sha256: a pack's file by the manifest of the pack
  version data/store.json records (store checkout or its history), any other file by the checkout's copy. Exit 1 on a mismatch;
  `--record` writes the installed sha256 (and bytes where the entry has them).
- tools/land.sh refuses the merge result when the provenance check fails and the merge touches data/asset-provenance.json,
  data/store.json or assets/ (beside the facts check), so no landing can leave a recorded hash and the store apart again.
- The 32 mismatches on main (not 17 any more): every one is a later, landed change of the installed file that was never
  recorded, none a recorded reinstall left unpushed: the Meshy community models were recoloured after their install
  (keep/meshy-community/*/before-recolour/ holds the recorded files) and their low texture variants and pictures rebuilt; the
  Wolf's Gate regraded (keep/meshy/places-2/wolfs-gate/installed-before-regrade/ holds the recorded file); the ruined wall
  kits and the desolation ruin walls were in the store with the recorded hash (2026-11-15, 11-19) and replaced by later pushes;
  the KayKit clip libraries, the ground textures and the cave stones are rebuilt by their tools (git files). So all 32 are
  recorded (`--record`); no store push was needed.
Validation: tests/test_provenance_store.py (rules on made-up records); `tools/store.sh provenance` exit 0 on the branch (32
before); quick gate.
Next action: land; none after.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: 6e76cb42b4. That is the landed commit. Verdict: LAND. Original: <storage>/ticket-analysis-1216/oldbugs-9-review.md.

## Independent review 2026-12-17 · 6e76cb42b4 · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: 6e76cb42b4
- verdict: land
- check: test_provenance_store.py
- source: <storage>/ticket-analysis-1216/oldbugs-9-review.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
