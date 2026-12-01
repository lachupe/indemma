---
name: indemma-new-map-intake
description: >-
  Take a new MMapper map export into Indemma: rekey room keys, found layer, registry rows, barrier words, door reads,
  stamped world files, relief, place readings, hand patches, house exceptions. Use when the user brings a new .mm2 or
  XML map, for map_rekey.py, or when preflight map-bound fails.
---

# New-map intake

Runs: the coordinator's session; a fresh Sonnet worker per briefed step ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The checklist (12 steps, in order, each with its command): docs/manual/new-map-intake.md; the map into the store: docs/manual/store-and-machine.md, "store.sh" (its paragraph on a new MMapper map). The integrator's job at a landing; a session prepares the map branch.

1. `python3 tools/preflight.py map-bound --map=$(tools/store_paths.py map)` names every file not yet made from the map.
2. Rekey once: `python3 tools/map_rekey.py --old OLD.xml --new NEW.xml` (report), then `--write`; after a merge that brought old keys, `--write --again` once. Never twice on a merge (it swapped moved ids back on 2026-11-25).
3. Then the checklist's steps 2-11 in order; `relief.json` must be solved with `bake.json`'s `relief_with` areas.
4. A conflicted hand layer goes through `tools/hand_merge.py`, never a hand resolution. Merging another map into ours: on an exit conflict the version with fewer arrows wins, a tie keeps ours, and the user decides each category first (manual, "Merging another player's map").
5. Gate: `tools/preflight.sh`, `tools/quick_gate.sh`; the package's bake and release verify are the coordinator's.
