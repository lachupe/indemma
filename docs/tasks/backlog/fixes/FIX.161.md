---
id: "FIX.161"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.161"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.161 — discovery_city_edges_smoke red on main: Guild Street's south cell and the Guild of Warriors have no space (<null>)
## Goal and scope

`tests/discovery_city_edges_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache discovery_city_edges_smoke`), the same failure both times:

```
ERROR: FAIL Guild Street's south cell is a space's footprint (<null>)
ERROR: FAIL The Guild of Warriors is the entrance of its house, a miniature, with nothing inside it (<null> <null>)
test_support: FAIL, exit 1 (failed is set; 2 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/discovery_city_edges_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/discovery_city_edges_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- discovery_city_edges_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/discovery_city_edges_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh discovery_city_edges_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `1d2112b29` (Merge farm-and-directions: Farm House, MAPEDIT.26 bridge, Fornost houses, direction checks (2026-10-11)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-ways): stale expectation, superseded by 1d2112b29 (FIX.135 819214295, the user's "Fornost's small houses at full size").**
FIX.135 dropped the library's nook (nook:map:3917) and rejected house:mume:2111468; the library's rooms (3916, 95679)
and the Guild (3898) stand in place in Fornost's frame, so Guild Street's south cell is no footprint and the guild's
house no space. The test now checks Fornost as it is (the library's rooms in that cell, the guild a room of the frame,
its floor whole in both modes) and runs the FIX.38/FIX.39 case (a town room's side with no way out onto an undrawn
house's footprint: a wall in both modes, no building counted, the anchor naming the street) on the first town room
that still has one (find_case(); on adra.xml 8011 The Rivendell Tailor Shop, east onto house:mume:1457434). Guild
Street's south side is no longer asked to be stone: the half no library room covers is the frame's ground by design
since FIX.66b (381e5d7d2). No code changed.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 89de26615 on mume-da/reds-ways (from origin/main 64dd9ba9b)
Implemented: tests/discovery_city_edges_smoke.gd: Fornost as FIX.135 draws it; the footprint case on a room found by rule
Validation: discovery_city_edges_smoke alone on adra.xml: before FAIL (2 failures, 2 checks ran), after ok (14 checks); quick gate on 9eec09290: "quick_gate: PASSED in 381 s" (exit 0; stairs, exit_lines, catacomb_entrance, falls_hand, discovery_city_edges, facing_ways, way_placement, elevation, architecture). The earlier gate on b90a8fe8b with town_sides, buildings, exit_directions and vertical_ways named: those four red, town_sides on 110069 alone, the other three the reds FIX.131 (6894), FIX.162 and FIX.180 (the Bear Market and General 113256) already file, none from this branch
Next action: none; the coordinator lands the branch
Blockers / unverified: the map is /home/aza/mume/adra.xml of 2026-09-20; not checked on the ThinkPad's map
