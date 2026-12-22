---
id: "FIX.163"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.163"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.163 — exit_lines_smoke red on main: lines at Bree-land and three more at Fornost (3898, 3906, 3926)
## Goal and scope

`tests/exit_lines_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache exit_lines_smoke`), the same failure both times:

```
ERROR: There are lines at Bree-land, the farms on the Road to Fornost
ERROR: At Fornost, ticked, the lines are the ones 2.1b left: ["102599|up|102600", "3864|east|3865"], not ["102599|up|102600", "3864|east|3865", "3898|west|3932", "3906|west|103261", "3926|east|102616"]
test_support: FAIL, exit 1 (failed is set; 223 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/exit_lines_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/exit_lines_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- exit_lines_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/exit_lines_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh exit_lines_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `6d314e630` (Merge arrows-apply: 58 stored arrow fixes (498 -> 353 arrows) (2026-10-11)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-ways): stale expectations; the lines were removed deliberately.**
- Bree-land (window round 117418): 6d314e630 (arrows-apply) stored A053 (119653 squashed beside 116818, two cells
  north) and A052 (116937 beside 116924); their jumps were the window's lines and it has none now. The spot is marked
  `none` and the test asks for no line there.
- Fornost ticked: 3898|west|3932, 3906|west|103261 and 3926|east|102616 went with 1d2112b29 (farm-and-directions:
  FIX.134 272ded514 the Crown of Arnor Inn and its Dining Hall, FIX.135 819214295 Olly's Tavern and the Guild of
  Warriors drawn in place, every exit in its direction). FORNOST_TICKED is the two storeys' lines left. No code changed.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: beb96cf19 on mume-da/reds-ways (from origin/main 64dd9ba9b)
Implemented: tests/exit_lines_smoke.gd: Bree-land's farms asked for no line (6d314e630); FORNOST_TICKED the two lines left (1d2112b29)
Validation: exit_lines_smoke alone on adra.xml: before FAIL (2 failures, 223 checks), after ok (223 checks); quick gate on 9eec09290: "quick_gate: PASSED in 381 s" (exit 0; stairs, exit_lines, catacomb_entrance, falls_hand, discovery_city_edges, facing_ways, way_placement, elevation, architecture). The earlier gate on b90a8fe8b with town_sides, buildings, exit_directions and vertical_ways named: those four red, town_sides on 110069 alone, the other three the reds FIX.131 (6894), FIX.162 and FIX.180 (the Bear Market and General 113256) already file, none from this branch
Next action: none; the coordinator lands the branch
Blockers / unverified: the map is /home/aza/mume/adra.xml of 2026-09-20; not checked on the ThinkPad's map
