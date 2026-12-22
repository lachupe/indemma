---
id: "FIX.410"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.410 — store.sh push from a checkout whose store.json is behind the store's pack head silently drops the newer files
## Goal and scope

The release's store push in package reds-1108 (store commit 681bd6ca, 2026-11-08) sent main's older props pack and dropped
six plank files. mume-0d had pushed them to the store from a branch (feat/398-deck-planks); they were restored in store
commit 9704af19.

The class: `tools/store.sh push` (tools/store_check.py) from a checkout whose `data/store.json` names an older store commit
for a pack than the store's latest commit for that pack. The push writes the checkout's files as the pack and silently drops
what the newer commit added. Any two sessions that push the same pack from different branches can lose each other's files
this way.

Fix at the source: before writing a pack, `store.sh push` compares the remote pack's head (the store's latest commit
touching that pack) with the commit `data/store.json` names for it. Where they differ, it refuses with the files that would
be dropped and how to resolve. Or it merges: keeps the files the newer head added that this checkout does not delete on
purpose. Refusing is the smaller change; merging needs a rule for deletes. Decide in the fix, and put the choice here.

## Acceptance

- A push whose store.json is behind the store's head for a pack never drops a file the head has without saying so: it
  refuses, or it merges and lists what it kept.
- A test on a made-up store repository (tests/test_store_*.py): head ahead with an added file, then a push from the older
  store.json is refused (or merged), and the file survives.
- The world pack's own branch rule (WORLD_BRANCH, one commit with no parent) is unchanged.

## Validation

The new Python test; the existing store tests (tests/test_store_check.py, tests/test_store_paths.py); the plain quick gate.

## Decisions and evidence

Found by the arch coordinator after the reds-1108 release push (store 681bd6ca dropped the planks; 9704af19 restored them).

## Handoff / resume

Done 2026-11-09 (the coordinator, for the user): guarded by its tests, nothing to see on screen.

Landed on main 430faa4e8 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: price (coordinator)
Blockers / unverified: none
