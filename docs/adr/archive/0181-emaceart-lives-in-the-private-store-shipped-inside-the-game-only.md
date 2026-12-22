# 0181 — The EmacEArt town pack lives in the private store and ships only inside the game
Status: superseded by 0457
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: release, assets, store   Tickets: FEAT.418

## The user's words
Relayed by the coordinator on 2026-11-29, not verbatim: emaceart into the private store as its own pack: yes.

## Context
The EmacEArt Slavic World Free pack (data/asset-provenance.json) is read at run time for towns, but it was in neither git
nor the store: each machine installed it by script, and each worktree linked the main checkout's copy. A release machine
had no way to get it. Its licence allows using and shipping the assets as part of a game, and forbids redistributing
them as standalone files, free or paid.

## Decision
- The pack is the private store's `emaceart` pack (`tools/store_check.py` PACKS, folder `assets/emaceart`). Every machine
  and worktree gets it by `tools/store.sh pull`, like the other packs. It stays out of git (the generated store block of
  `.gitignore`).
- `tools/install-town-pack.sh` only takes a new download in, followed by an import and `tools/store.sh push --only=emaceart`.
- A release ships it inside its `emaceart` pack (ADR 0177), never as loose files.
- The store repository stays private. A public release still needs the licence check ADR 0178 names.

## Why
A release must hold every model the game draws; the store is where the project keeps files outside git, and a private
repository used by the project's own machines is not redistribution of the files.

## Consequences
- Worktrees no longer link `assets/emaceart` into the main checkout, so the link-loop guard in `run.sh` and
  `tools/repair_emaceart_imports.py` are gone.
- Refines the user's 2026-10-04 rule (paid or redistribution-restricted packs stay behind install scripts) for this
  pack; the Low World kit stays behind `tools/install-lowworld.sh`.

## Sources
FEAT.418; data/asset-provenance.json; tools/store_check.py; the coordinator's notes, 2026-11-29.
