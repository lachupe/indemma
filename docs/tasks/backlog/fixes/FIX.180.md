---
id: "FIX.180"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.180"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.180 — vertical_ways_smoke red on main: golden: 1 added, General (113256) up to Garden of the Ainur (112516) far
## Goal and scope

`tests/vertical_ways_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache vertical_ways_smoke`), the same failure both times:

```
ERROR: The ways up and down drawn the wrong way round or too flat (FIX.125's open queue) is not as recorded:
tests/golden/vertical_ways.json: 1 added, 0 removed, 0 changed (252 recorded, 253 now)
  totals: checked 2515, passed 1625 -> 1624, exempt {"crossing_cut":525,"deathtrap":11,"maze":2,"one_way":99,"random_or_special":1}, queue {"beside":239,"cellar":1,"far":4,"same_cell":1,"storeys":7} -> {"beside":239,"cellar":1,"far":5,"same_cell":1,"storeys":7}
  far, Cafe Francais: 1 added
      + General (113256) up to Garden of the Ainur (112516), frame rule, rises 0.00; 8 cells apart [far]
  the whole report: /home/aza/.local/share/mume3d-tests/godot/app_userdata/MUME · Room Playground/golden-vertical_ways-report-114730.txt
  If the change is meant, and every group above is one it meant: tests/accept_golden.sh vertical_ways_smoke "why" (a commit of its own; tests/golden.gd has the rules)
FAILED: The ways up and down drawn the wrong way round or too flat (FIX.125's open queue) is not as recorded:
test_support: FAIL, exit 1 (failed is set; 5 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/vertical_ways_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/vertical_ways_smoke.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

The Bear Market (113272) and General (113256) in special:mume:874222 are the rooms FIX.131 changed (113256 accepted as a cellar, 6894 taken back, 2026-10-13); FIX.131 already noted room_sky_smoke red on 113272 as out of its scope. The three may be one case.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- vertical_ways_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/vertical_ways_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh vertical_ways_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `95ccf8ac1` (found: refresh after FIX.131 (12 entries accepted by hand) (2026-10-13)); bisected as FIX.162; git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: as FIX.162: the one added line is General (113256) up to Garden of the Ainur (112516); accept the golden citing 95ccf8ac1. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-expect): a stale golden, superseded by 95ccf8ac1.** The accept's report was the one line above and nothing else: General (113256) up to Garden of the Ainur (112516), far. Accepted with `tests/accept_golden.sh vertical_ways_smoke`, citing 95ccf8ac1, in a commit of the golden alone.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 7faf36456 on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: tests/golden/vertical_ways.json accepted (1 added: 113256|112516 far)
Validation: red on 64dd9ba9b (reproduced by the accept run); the accept run's own checks ok (5 checks); `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/vertical_ways_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
