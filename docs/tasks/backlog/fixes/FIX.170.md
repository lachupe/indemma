---
id: "FIX.170"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.170"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.170 — inventory_smoke red on main: a lembas wafer without the bread glyph
## Goal and scope

`tests/inventory_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache inventory_smoke`), the same failure both times:

```
ERROR: a lembas wafer with the bread glyph
test_support: FAIL, exit 1 (failed is set; 231 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/inventory_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/inventory_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- inventory_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/inventory_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh inventory_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `ab78d85e5` (Add generic inventory art defaults for every item type (2026-10-11)); first-parent to 0ba8f3424 (a merge into codex/hud-layout-resize), then 45ea63bb3 (a merge of main), then ab78d85e5; git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: probably a stale expectation: the lembas wafer now has the default art rather than the bread glyph. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-expect): a stale expectation, superseded by ab78d85e5.** Since ab78d85e5 an item without art of its own is drawn with its kind's default picture (then the category's, then misc), not bare with its glyph; since 976a52cab (2026-10-12) the lembas wafer even has its own image. The check wanted `texture == null`. It now wants the wafer classed as bread (glyph `bread`) and drawn with the picture the art index names for "lembas wafer", else the food/bread default, compared by path: an item with the wrong picture or none still fails.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: f6af9c24c on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: tests/inventory_smoke.gd: the wafer's check as above, the reason beside it
Validation: red before ("a lembas wafer with the bread glyph"), ok after: 231 checks, adra.xml; `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/inventory_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
