---
id: "FIX.168"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.168"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.168 — hooks_smoke red on main: the hooks do not reach the flags line
## Goal and scope

`tests/hooks_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache hooks_smoke`), the same failure both times:

```
ERROR: and reach the flags line
test_support: FAIL, exit 1 (failed is set; 29 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/hooks_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/hooks_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- hooks_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/hooks_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh hooks_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `60bb172cb` (Merge hud-v1-r2: HUD v1 second round (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: with FIX.172 and FIX.167. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-hud): stale expectation**, the same as FIX.172: since 7613ea0ac (merged in
60bb172cb) the flags line beside the name holds only symbols; a word without one ("hooked <id>") is on its hover and in
Details (`flag_words()`). The check now reads `flag_words()` and `flags.tooltip_text`.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 4be7b967c (with FIX.172 and FIX.167)
Implemented: tests/hooks_smoke.gd checks a flag source's words reach the flags line's hover and Details
Validation: hooks_smoke green alone on adra.xml (29 checks); red before
Next action: none
Blockers / unverified: none
