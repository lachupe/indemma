---
id: "FIX.167"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.167"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.167 — ground_field_smoke red on main: the shader still reads the old mouth/reach/cut lines it should not
## Goal and scope

`tests/ground_field_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache ground_field_smoke`), the same failure both times:

```
ERROR: the shader still reads: float mouth = shore_margin - MOUTH_FADE * smoothstep(0.0, MOUTH_REACH, from_side[side]);
ERROR: the shader still reads: reach = smooth_max(reach, mouth, 0.001 + 1.5 * smoothstep(0.0, 3.0, from_side[side]));
ERROR: the shader still reads: float cut = from_side[side] - mix(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy);
test_support: FAIL, exit 1 (failed is set; 85 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/ground_field_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/ground_field_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- ground_field_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/ground_field_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh ground_field_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `60bb172cb` (Merge hud-v1-r2: HUD v1 second round (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: with FIX.172 and FIX.168; odd for a shader check, so look at what that merge brought from main. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-hud): stale expectation.** 298f75d53 "Shaders: no vector indexed by a variable
(OpVectorExtractDynamic)", in the hud-v1-r2 branch merged by 60bb172cb, rewrote every `from_side[side]` in
terrain_body.gdshaderinc as `body_pick4(from_side, side)` on purpose (a driver workaround); the formulas are the same.
The three lines the test looks for now carry the new spelling, with the commit cited beside them.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 4be7b967c (with FIX.172 and FIX.168)
Implemented: tests/ground_field_smoke.gd's three shader lines as 298f75d53 wrote them
Validation: ground_field_smoke green alone on adra.xml (85 checks); red before (three lines)
Next action: none
Blockers / unverified: none
