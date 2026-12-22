---
id: "FIX.175"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.175"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.175 — room_sky_smoke red on main: Town roofs: 113272 Bear Market (roofed) is not indoors
## Goal and scope

`tests/room_sky_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache room_sky_smoke`), the same failure both times:

```
ERROR: Town roofs: every room they name is a roofed building, indoors, never SUNDEATH (1 not: 113272 Bear Market (roofed))
FAILED: Town roofs: every room they name is a roofed building, indoors, never SUNDEATH (1 not: 113272 Bear Market (roofed))
test_support: FAIL, exit 1 (failed is set; 20 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/room_sky_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/room_sky_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

The Bear Market (113272) and General (113256) in special:mume:874222 are the rooms FIX.131 changed (113256 accepted as a cellar, 6894 taken back, 2026-10-13); FIX.131 already noted room_sky_smoke red on 113272 as out of its scope. The three may be one case.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- room_sky_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/room_sky_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh room_sky_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `6cc929383` (Merge readings-p3b-look-sky: the readings' sky as look only (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: the look-only sky conversion FIX.131 already named; decide whether the Bear Market (113272) should stay a roofed town room (the town roofs list) or the check follow the conversion. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-expect), by the user's decision.** The user, 2026-10-14: "I do not know it. I do not really care until I see it in the game. Get it off tests, make it lid, cellar - whatever you want. I do not want it breaking tests every second time, whatever happens with it." The Bear Market's place reading (P3b-look: "under_rock, built", `look_sky: underground`) draws it under rock since 6cc929383, so MapBuildings no longer encloses it, while its FIX.50 town-roofs hand entry still says roofed and indoors. The reading kept: its words (a market hall with four guildhall doors, "this unpleasant abode", a way up out of it, under the Troll Warrens) fit a hall built under rock; no layer changed (a layer change would need a found refresh). tests/room_sky_smoke.gd skips 113272 and General (113256) in the town-roofs list (`UNTESTED_ROOMS`, the reason beside it); the other 244 town-roof rooms and the eight named Grey Havens rooms are checked as before. tests/buildings_smoke.gd's cellar check skips the two as well (FIX.131's commit). The goldens of exit_directions_smoke, vertical_ways_smoke and props_golden_smoke still record these rooms with the whole map (accepted in FIX.162/FIX.180): a later change to them shows there as a golden to accept.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 57f9f88d0 on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: tests/room_sky_smoke.gd: UNTESTED_ROOMS (113272, 113256) out of the town-roofs list
Validation: red before (113272 Bear Market), ok after: 20 checks, 244 town-roof rooms, adra.xml; `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/room_sky_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
