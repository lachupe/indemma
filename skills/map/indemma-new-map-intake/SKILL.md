---
name: indemma-new-map-intake
disable-model-invocation: true
description: >-
  Take a new MMapper map export into Indemma: rekey room keys, found layer, registry rows, barrier words, door reads,
  stamped world files, relief, place readings, hand patches, house exceptions. Use when the user brings a new .mm2 or
  XML map, for map_rekey.py, or when preflight map-bound fails.
---

# New-map intake

Runs: the coordinator's session; an Opus subsession per briefed step ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Use [map intake](../../../docs/manual/new-map-intake.md). Indemma owns the seed in `data/map/` (ADR 0265).
The coordinator publishes the export through the store and runs the landing. Prepare the changes on a branch.

1. Preserve the old seed. Run `python3 tools/map_import.py STORE_EXPORT.xml --dry-run` with the stored export,
   inspect conflicts and follow the import procedure. Review the seed changes before rekeying.
2. Compare the old and new **seed directories** with `python3 tools/map_rekey.py --old OLD_SEED --new data/map`.
   Follow the checklist for applying the report and guarding against duplicate rewrites.
3. Check the dependent files in order with `python3 tools/preflight.py map-bound --map=data/map`.
4. A conflicted hand layer goes through `tools/hand_merge.py`, never a hand resolution. Merging another map into ours: on an exit conflict the version with fewer arrows wins, a tie keeps ours, and the user decides each category first (manual, "Merging another player's map").
5. Gate: `tools/preflight.sh`, then `tools/quick_gate.sh --landing` once on the tip ([indemma-gate-and-hand-over](../../landing/indemma-gate-and-hand-over/SKILL.md)); the package's bake and release verify are the coordinator's.
