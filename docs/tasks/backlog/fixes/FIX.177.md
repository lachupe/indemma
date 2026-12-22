---
id: "FIX.177"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.177"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.177 — stairs_smoke red on main: 100835 Small Cavern slope down: no way built; SCRIPT ERROR wall_gap
## Goal and scope

`tests/stairs_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache stairs_smoke`), the same failure both times:

```
ERROR: Room 100835 (Small Cavern) slope down CAVERN: no way built
FAILED: Room 100835 (Small Cavern) slope down CAVERN: no way built
SCRIPT ERROR: Invalid access to property or key 'wall_gap' on a base object of type 'Dictionary'.
test_support: FAIL, exit 1 (failed is set, 1 SCRIPT ERROR(s); 289 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/stairs_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/stairs_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- stairs_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/stairs_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh stairs_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `11487c32d` (Merge facing-ways: one narrow stair in the lower room, facing its partner (2026-10-11)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-ways): stale expectation, superseded by 11487c32d (facing-ways); the SCRIPT ERROR was the test's own.**
Since the facing ways the upper end of a facing pair (or either end of a flat one) is drawn as its arrow alone
(RoomWays.arrow_only(): no Way node, no hole). 100835 Small Cavern's slope down is one, so "no way built" was the design,
and measure_way()'s "no way built" result carried no `wall_gap`, which the gaps loop read: the SCRIPT ERROR, which also
stopped the test before its later checks. The check it hid, "Some real room's two flights share one well", is
superseded by the same landing: RoomLayout.well_joiner() leaves "facing" ways out, and on adra.xml (2026-09-20) 81 of
the 82 real rooms with two flights face both partners (the last, 4000, one), so no real room shares a well any more.
measure_way() takes an arrow-only way as fitting when nothing is built and no hole cut; every result carries the
three gaps; the real map's wells are counted, not required (the fixtures keep the well check). No code changed.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 122e4755b on mume-da/reds-ways (from origin/main 64dd9ba9b)
Implemented: tests/stairs_smoke.gd: arrow-only ways measured as such (11487c32d), gaps on every result, the real map's shared well counted rather than required
Validation: stairs_smoke alone on adra.xml: before FAIL (1 failure + 1 SCRIPT ERROR, 289 checks), after ok (366 checks); quick gate on 9eec09290: "quick_gate: PASSED in 381 s" (exit 0; stairs, exit_lines, catacomb_entrance, falls_hand, discovery_city_edges, facing_ways, way_placement, elevation, architecture). The earlier gate on b90a8fe8b with town_sides, buildings, exit_directions and vertical_ways named: those four red, town_sides on 110069 alone, the other three the reds FIX.131 (6894), FIX.162 and FIX.180 (the Bear Market and General 113256) already file, none from this branch
Next action: none; the coordinator lands the branch
Blockers / unverified: the map is /home/aza/mume/adra.xml of 2026-09-20; not checked on the ThinkPad's map
