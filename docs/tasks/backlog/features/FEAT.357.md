---
id: "FEAT.357"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.357 — land_package preflight: cheap checks right after the merge, before any bake
## Goal and scope

The user, 2026-11-25: "preflight ~30 s after the merge in land_package: cheap tests + every map-bound file made from the landing's
map". `tools/land_package.sh` (plain and `--resume`) runs `tools/preflight.sh` right after the merge, the spec apply and the found
refresh, before `tools/land.sh` and its bake, and fails the package there (step `preflight`, `<storage>/packages/NAME/preflight.log`)
when something that needs no bake is red. Owned paths: `tools/preflight.py`, `tools/preflight.sh`, the step in `tools/land_package.sh`,
`tests/test_preflight.py`, the split `tests/test_house_walls.py` / `tests/test_house_walls_baked.py`, docs/manual/landing.md.

## Acceptance

- The preflight runs (a) the preflight tier, chosen by rule (`tools/preflight.py modules [--why]`): Python modules that name committed
  data, no file the bake writes (bake/manifest.py OUTPUTS, readings_sides.json, PACK_EXTRAS, props.json.gz) and none of the gate or
  landing scripts; (b) `tools/preflight.py map-bound`: pandora_match and terrain_facts stamped with the map's sha1, relief.json through
  the bake's own `knowledge.load_relief()` (map, relief_with, room keys), door_reads / barrier_words / readings_places keyed by rooms of
  the map, and the tier still holding the modules that check the rest (place restamp, registry, barrier words, readings_places);
  (c) `place_by_hand.py check` of each spec the package applied: a STALE, LOST or CLASH line fails, exits that do not meet are counted.
- About 30 s on main; `tools/preflight.sh --dry-run` and `land_package.sh --resume NAME --dry-run` show the step.
- tests/test_preflight.py: no module of the tier spells a baked file's path; the classifier's rule; the baked names come from the
  manifest; the covering modules stay in the tier; map-bound names a wrong stamp, a foreign room key, a relief reading read with other
  areas, a covering module out of the tier; the dry run runs nothing.

## Validation

`python3 -m unittest tests.test_preflight`; `tools/preflight.sh` on main (PASSED, 74 modules, 27 s with rivendell.json checked);
on the s1126a package state c05bc7796 (merge + specs + found refresh, before its fix 202de5d3b) it FAILED in 23 s on exactly the two
reds that came after the 33-min bake (test_house_walls 95209, test_place_reading under-an-overhang); `tools/quick_gate.sh`.

## Decisions and evidence

- Why: s1126a (2026-11-26) failed its quick gate after a 33-min bake on two Python tests that need no bake, each a resume and a rebake.
  quick_gate's `reads_world` sorted both after the bake: test_house_walls held a baked-world class beside its answer checks, and
  test_place_reading names data/world/pandora_match.json, a committed map-bound input, not a bake output. The preflight's rule asks
  the bake manifest what the bake writes instead. test_house_walls is split so its cheap half runs in the preflight.
- `place_by_hand.py check` counts exits that do not meet (rivendell.json: 37 on main), so only stale/lost/clash lines fail.
- Follow-up (not done): quick_gate's `reads_world` could take the same manifest rule, so land.sh's `before` phase catches these too.

## Handoff / resume

Updated: 2026-11-26 CET
Commit: tools/batch-c (see stage)
Implemented: tools/preflight.py, tools/preflight.sh, the step in land_package.sh, tests, manual
Validation: unit tests, preflight on main and on the s1126a red state, quick gate
Next action: land with the next package (tools only, no bake)
Blockers / unverified: no real package has run the step yet
