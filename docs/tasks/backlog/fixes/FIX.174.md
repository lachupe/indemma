---
id: "FIX.174"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.174"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.174 — props_golden_smoke red on main: golden: 4 added, 10 changed (huts and houses gained by readings)
## Goal and scope

`tests/props_golden_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache props_golden_smoke`), the same failure both times:

```
ERROR: What every room holds (room_props(), room_items(), seeded_items()) is not as recorded:
tests/golden/props_rooms.json: 4 added, 0 removed, 10 changed (15662 recorded, 15666 now)
  totals: rooms 29991, rooms_holding 15662 -> 15666, items 31151 -> 31164, seeded_rooms 2571, dump_sha256 "becc021ba5c1a49423aca38d3f1a43b89c12ecfaad8a9f9b93a7852e45b9bbf9" -> "be00abe853924fc65e46ee72f2b419c44fb6d10b1722b6e1d4099cb4c6814cb3"
  Dunland: 2 changed
      ~ Inside a Dobac Hold (18798): gained reading:hut:round@south#1
      ~ Inside a Dobac Hold (18799): gained reading:hut:round@north#1
  Eregion: 2 changed
      ~ Behind the Village (13002): gained reading:hut:round@north#1
      ~ Hills of Dunland (13068): gained reading:hut:round@northeast#1
  the Road to Grey Havens: 1 added, 1 changed
      + Beside the Road (1364) now holds: reading:house:timber_cozy@south#0
      ~ By the Rear of a Building (1366): gained reading:house:timber_cozy@south#0
  the Shire: 1 added, 1 changed
      + A Green Meadow (2476) now holds: reading:house:shire@east#0
      ~ Maggot's Farm (3144): gained reading:house:shire@west#0
  Bree: 1 changed
      ~ At the Woodworkers' Cabins (117619): gained reading:hut:timber@north#1
  the Lorien Surroundings: 1 changed
      ~ The Copse of Trees (98595): the same 3 items in another order, a detail of one differs (its evidence, where it stands, its fingerprint, a seeded accent): diff the dump
  the Northern Anduin Vale: 1 changed
      ~ Grazing Fields along a Ridge on a Low Hill (8990): gained reading:barn:timber_ruined@north#0
  the Old Forest: 1 added
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/props_golden_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/props_golden_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- props_golden_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/props_golden_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh props_golden_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `d496d8fd7` (Merge readings-p5-built: frontages, tent walls and the waterfall add-ons (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: a golden: the added and changed lines are readings' huts and houses; likely accept citing it, after a look. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-expect): a stale golden, superseded by d496d8fd7.** The landing's CHANGELOG entry says on adra.xml "of 34 readings 7 rooms draw one (house 6, barn 1), the huts' 10 rooms gain 6 seconds". The full report is exactly that: houses beside 1364, 1366, 2476, 3144, 3128 and 117338, a ruined barn beside 8990, a second hut (`#1`) in 18798, 18799, 13002, 13068, 117619 and 111597, plus The Copse of Trees (98595) holding its same 3 items in another order (the landing reordered that room's readings_props entry). Nothing else. Accepted citing d496d8fd7, in a commit of the golden alone.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: f163a6528 on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: tests/golden/props_rooms.json accepted (4 added, 10 changed)
Validation: red on 64dd9ba9b (reproduced by the accept run); the accept run's own checks ok (9 checks); `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/props_golden_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
