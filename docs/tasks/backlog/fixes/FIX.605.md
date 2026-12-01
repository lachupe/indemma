---
id: "FIX.605"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-22 CET
Commit: none
Implemented: none
Validation: none
Next action: list the 17, decide per file (push or record), add the check
Blockers / unverified: none
