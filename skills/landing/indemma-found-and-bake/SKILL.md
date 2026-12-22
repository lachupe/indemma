---
name: indemma-found-and-bake
disable-model-invocation: true
description: >-
  The coordinator's found layer and release bake for Indemma (found_refresh.sh, found.gd, release.sh, compare.py,
  baseline.sh, pushing the world pack, bake/needs.py, NEEDS BAKE). Use only as the designated integrator or coordinator,
  or to answer "does this branch need a bake", "why is found.json stale", "compare two bakes". Workers never bake.
---

# Found layer and bake

Runs: the coordinator's own session; never delegated ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands and traps: docs/manual/found-and-bake.md; landing a package: docs/manual/landing.md and docs/COORDINATOR.md.

Owners (ADR 0212): a new bake stage is a writer; it adds its row to docs/contracts/facts.json and gets one architecture review before it lands. A record that takes over a rule deletes the game's old rule in the same landing; no fallback "for a bake before it" (decision 6).

1. Workers: no bake, no `preview_bake.sh`, no `release.sh`, never write `found.json`. Say "NEEDS BAKE" in the hand-over (handover_check prints it) and let the coordinator's package bake.
2. Does a branch need a bake: `python3 -m bake.needs` (the one NEEDS BAKE answer; land.sh asks it). Tools, tests and docs land without one.
3. found.json has one writer: `tools/found_refresh.sh --map=$(tools/store_paths.py map) --dry-run`, then without it; exit 1 lists unexplained entries and leaves the file untouched. Never hand-merge found.json: take either side and refresh.
4. The release bake runs inside `tools/land_package.sh` (merge, found refresh, `land.sh --gate --bake`); one bake per package, batched, started at the 13:00 or 22:00 window (ADR 0421). Wait with `tools/wait_for.sh package-NAME`. A red: fix on the branch and `land_package.sh --resume NAME BRANCH`.
5. A bake refactor that should change no byte: `bake/baseline.sh check fast`; two bakes: `python3 -m bake.tools.compare A B`.
6. The world pack: `tools/store.sh push --only=world` (land_package does it; on a failed push `--resume` publishes the pending pack first).
