---
id: "FIX.422"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.422 — Cave holes (Pit/Rim) on flat ground sink wholly into the land or stand in water: rules_build_smoke red since the hole replaced the mouth
## Goal and scope

A cave in the open land (the hole of FEAT.144 T13: a funnel and a ring of boulders, CaveHole) is seen by `tests/rules_build_smoke.gd` (map tier,
red on main e76838d97 in its two portal checks) as two faults of the models of the world:

- Standing in water: Underground Stream (space:underground-stream-4), Watery Cave (watery-cave-2) and Wet Cave behind the Waterfall; a hole
  and its ring about 8 across in a river or lake. ModelFooting.off_water() finds no dry spot within MOVE_LIMIT, or never runs for these.
- Wholly under the land: Small Cavern (small-cavern-3), Watery Cave and one Entrance to a Dreadful Cave (the 7.5 hole; the other, a 32-across
  Brow/Rock mouth, is a face mouth): the whole model (about 1.4 high) sits below the lowest land under it (ground 9.35 to 9.72 at the
  Small Cavern). The hole is seated INTO_FACE at its door's floor (footing_of() / the MOUTHS rule), but there is no face behind it, so a floor
  lower than the land swallows it and the player sees no hole.

Owned paths: src/runtime/world/model_footing.gd (seat, footing_of), src/runtime/rooms/cave_hole.gd. Found by the verifier of 2026-11-09; the test
was left as it is (a rule any correct map satisfies).

## Acceptance

- A hole on flat ground shows its rim over the land it stands in (not wholly buried), and none stands in water (moved off, or its place drawn dry).
- `rules_build_smoke` green unchanged.

## Validation

`tests/run_all.sh --no-cache rules_build_smoke cave_mouths_smoke`, then the plain quick gate.

## Decisions and evidence

Probe 2026-11-09 on the worktree of fix/verifier-1109-doors; verifier logs under .git/verifier/runs/e76838d97/map/rules_build_smoke.log.

## Handoff / resume

Updated: 2026-11-09
Commit: fix/verifier-1109-doors
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: ModelFooting.hole_level(): a cave hole (CaveHole, not inside, not set in a face) sinks its rim to the land under the funnel's middle with a foot of rock where the ring's land falls away; on water (after off_water finds no dry spot) it is not drawn (meta no_hole). tests/cave_hole_seat_smoke.gd holds the rule on made-up land (a slope, water); cave_mouths_smoke accepts a hole-less water cave. The 32-wide Brow/Rock mouth of the Dreadful Cave passed rules_build after the change (it was within the buried allowance once the holes stopped adding to it)
Validation: cave_hole_seat_smoke, rules_build_smoke, cave_mouths_smoke, placement_contract_smoke pass --no-cache on the branch
Next action: none
Blockers / unverified: none
