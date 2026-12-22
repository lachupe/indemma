---
id: "FIX.172"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.172"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.172 — notables_smoke red on main: the notables' words (⌂ ☼) do not reach the room panel
## Goal and scope

`tests/notables_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache notables_smoke`), the same failure both times:

```
ERROR: the words reach the room panel: ⌂ ☼
test_support: FAIL, exit 1 (failed is set; 752 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/notables_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/notables_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- notables_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/notables_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh notables_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `60bb172cb` (Merge hud-v1-r2: HUD v1 second round from the user's first look in the game (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: the same landing turned hooks_smoke (FIX.168) and ground_field_smoke (FIX.167) red. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-hud): stale expectation.** 7613ea0ac (HUD v1 second round, merged in 60bb172cb)
made `InfoBar.flags`, the line beside the room's name, hold only the symbols of `InfoBar.SYMBOLS` (⌂ City, ☼ lit ...);
every word is on its hover (`tooltip_text`) and in the Details window's Kind (`flag_words()`). The test looked for
"weapon shop" in the label's text, now "⌂ ☼". It now checks the word is in `flag_words()` and on the hover.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 4be7b967c (with FIX.168 and FIX.167)
Implemented: tests/notables_smoke.gd looks for the words where 60bb172cb/7613ea0ac put them (hover and Details)
Validation: notables_smoke green alone on adra.xml (752 checks); red before (the line above)
Next action: none
Blockers / unverified: none
