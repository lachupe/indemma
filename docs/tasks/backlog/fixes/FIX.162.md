---
id: "FIX.162"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.162"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.162 — exit_directions_smoke red on main: golden: 6 added, 2 removed, the Bear Market (113272) and General (113256) in special:mume:874222
## Goal and scope

`tests/exit_directions_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache exit_directions_smoke`), the same failure both times:

```
ERROR: Exits not drawn the way they say (direction first; the user, 2026-10-11) is not as recorded:
tests/golden/exit_directions.json: 6 added, 2 removed, 0 changed (859 recorded, 863 now)
  totals: checked 85356, passed 79481 -> 79477, exempt {"crossing":1934,"deathtrap":91,"facing_ledge":28,"maze":1340,"open_air_ledge":1106,"random_or_special":517}, queue {"compass/in backwards":17,"compass/in backwards, inside a place":78,"compass/in sideways":20,"compass/in sideways, inside a place":74,"compass/out backwards":73,"compass/out backwards, inside a place":27,"compass/out sideways":5
  compass/out backwards, inside a place, under no area: 4 added
      + Bear Market (113272) east to Classes Circle (Warriors) (113276), drawn at (-22.0, -109.625) and (-23.0, -107.0) in special:mume:874222 [compass/out backwards, inside a place]
      + Bear Market (113272) south to Classes Circle (Mages) (113273), drawn at (-22.0, -109.625) and (-24.0, -108.0) in special:mume:874222 [compass/out backwards, inside a place]
      + Classes Circle (Mages) (113273) north to Bear Market (113272), drawn at (-24.0, -108.0) and (-22.0, -109.625) in special:mume:874222 [compass/out backwards, inside a place]
      + Classes Circle (Warriors) (113276) west to Bear Market (113272), drawn at (-23.0, -107.0) and (-22.0, -109.625) in special:mume:874222 [compass/out backwards, inside a place]
  gone, under no area: 2 removed
      - 113256|south|113266 no longer in the queue (was compass/in sideways, inside a place)
      - 113266|north|113256 no longer in the queue (was compass/in sideways, inside a place)
  vertical/in beside_flat, inside a place, Valinor: 1 added
      + Garden of the Ainur (112516) down to General (113256), drawn at (-14.0, -109.0) and (-22.0, -109.625) in special:mume:874222 [vertical/in beside_flat, inside a place]
  vertical/in beside_flat, inside a place, under no area: 1 added
      + General (113256) up to Garden of the Ainur (112516), drawn at (-22.0, -109.625) and (-14.0, -109.0) in special:mume:874222 [vertical/in beside_flat, inside a place]
  the whole report: /home/aza/.local/share/mume3d-tests/godot/app_userdata/MUME · Room Playground/golden-exit_directions-report-114519.txt
  If the change is meant, and every group above is one it meant: tests/accept_golden.sh exit_directions_smoke "why" (a commit of its own; tests/golden.gd has the rules)
FAILED: Exits not drawn the way they say (direction first; the user, 2026-10-11) is not as recorded:
test_support: FAIL, exit 1 (failed is set; 3 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/exit_directions_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/exit_directions_smoke.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

The Bear Market (113272) and General (113256) in special:mume:874222 are the rooms FIX.131 changed (113256 accepted as a cellar, 6894 taken back, 2026-10-13); FIX.131 already noted room_sky_smoke red on 113272 as out of its scope. The three may be one case.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- exit_directions_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/exit_directions_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh exit_directions_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `95ccf8ac1` (found: refresh after FIX.131 (12 entries accepted by hand) (2026-10-13)); bisected first-parent from the golden's accept (3ac498f71) to 89eeaaf49, a merge of main into the FEAT.26 branch, then inside main (b00f97edf..38517b198); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: a stale golden: e024be88a (113256 a cellar by the user's answer) is green, the found refresh after it red, and every changed line names the Bear Market/General rooms of special:mume:874222; accept the golden citing 95ccf8ac1. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-expect): a stale golden, superseded by 95ccf8ac1.** The accept's report was exactly the failure above and nothing else: 6 added, 2 removed, every entry naming the Bear Market (113272), General (113256) or their neighbours in special:mume:874222 (Classes Circle 113273/113276, 113266, Garden of the Ainur 112516). Accepted with `tests/accept_golden.sh exit_directions_smoke`, citing 95ccf8ac1 (the found refresh after FIX.131, which followed the user's answer that 113256 is a cellar), in a commit of the golden alone.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 46dcc6fd8 on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: tests/golden/exit_directions.json accepted (6 added, 2 removed; only the Bear Market/General rooms of special:mume:874222)
Validation: red on 64dd9ba9b (the record's failure, reproduced by the accept run); the accept run's own checks ok (3 checks); `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/exit_directions_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
