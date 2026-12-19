---
name: indemma-store-and-machine
disable-model-invocation: true
description: >-
  The Indemma shared store (store.sh pull/check/push, data/store.json, packs, the world branch; the library, the release
  set and release or library checkouts), keep/ and storage/,
  machine settings (machine.sh, machine.conf, Godot slots, run.sh flags) and probes. Use for "store check fails",
  missing packs or files, pushing a model pack, slot or niceness questions, exit 75.
---

# Store and machine

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The stores (ADR 0193, 0196, 0198): the **library** is the store's packs, every installed file, private; the **release
set** `data/release/<pack>.txt` names, per file, what a release holds, and a release checkout holds nothing else; **closed**
files (`redistribution_allowed: false`) ship only inside built packs; a public open-assets repository and a private closed
one are planned (FEAT.440 steps 6 to 9). Where each asset lives: docs/current/asset-stores.md; the lifecycle (find, add,
reserve, retire, release): skill indemma-manage-assets.

Commands and traps: docs/manual/store-and-machine.md; where a file goes: docs/manual/store-and-machine.md "Where a file goes" (ADR 0096); setup: docs/setup.md.

1. `tools/store.sh check` (read-only; exit 0 only on "OK: every file the records name is here"), `pull` after `data/store.json` moved, `pull --local` in a worktree's setup. A checkout holds only the release set (`data/release/`, ADR 0196) unless it was made a library checkout with `pull --library`; `tools/release_set.py mode` says which.
2. Push a pack you changed: `tools/store.sh push --only=PACK[,..]`, then commit `data/store.json` on your branch. The `world` pack is the coordinator's (one bake per release). On a conflict it names the file and stops: never force.
3. Where a file goes: skill indemma-where-files-go. No machine paths in committed files (`tools/store_paths.py` prints them).
4. Machine facts come from `tools/machine.sh --show` (slots, jobs, NICE, SCRATCH, SCREEN, CAPTURES, ROLE, TEST_HOST; the key table: docs/manual/store-and-machine.md), never typed numbers. Run Godot through `run.sh` / `tools/godot_slot.sh --headless`; exit 75 is no slot: run again later, never bypass a lock.
5. Wait for a job only on its record: `tools/wait_for.sh NAME`; never `pgrep -f` or a log loop. To start a job when the machine is free: `tools/job.sh start --when-free NAME -- CMD` (one first-come queue; no package, low memory pressure), never an until/grep loop over `job.sh list` (job.sh refuses it; FIX.967).
6. A new MMapper export goes through indemma-new-map-intake. Only the reviewed seed in `data/map/` supplies rooms and exits.
