---
id: "FIX.171"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.171"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.171 — native_bands_smoke red on main: the C++ band body differs from GDScript's on 5 bodies (piece counts)
## Goal and scope

`tests/native_bands_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache native_bands_smoke`), the same failure both times:

```
ERROR: FAIL body 20 (hedge '', side 0): 22 pieces by GDScript, 22 by C++, depth 3.8203 vs 3.8203, missed false
ERROR: FAIL body 27 (rock 'thorns', side 3): 15 pieces by GDScript, 15 by C++, depth 4.8119 vs 4.8119, missed false
ERROR: FAIL body 40 (hedge '', side 0): 21 pieces by GDScript, 19 by C++, depth 3.9646 vs 3.9646, missed false
ERROR: FAIL body 57 (rock 'thorns', side 1): 22 pieces by GDScript, 25 by C++, depth 2.8656 vs 2.8656, missed false
ERROR: FAIL bodies: 56 of 60 alike, 1037 pieces, 4 strips
test_support: FAIL, exit 1 (failed is set; 75 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/native_bands_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/native_bands_smoke.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- native_bands_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/native_bands_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh native_bands_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Verdict (2026-10-14, mume-da/reds-ground): the C++ side drifted; real bug fixed.** Every failing body's made-up
ctx carries `tall` other than 1 (bodies 20 and 57 at 1.4, 27 and 40 at 0.65), and each plants a thicket of hedge
bodies (a plain hedge, or thorns on rock); every body with `tall` 1 was alike. `bc98a2d48` (MAPEDIT.24, 2026-10-10, the High Hay at Buckland's North-Gate) taught
GDScript's `RoomBands.band_thicket()` to scale each hedge body by `ctx.tall` (`height *= float(ctx.get("tall", 1.0))`);
the C++ twin in `native/band_body/src/body.cpp` (`band_thicket()`, from `2d5016ece`, 2026-10-09) never followed, so the
heights, and with them the widths that decide how many pieces fit along the band, differed. Since fast rooms is on by
default (`f0503e3b2`, 2026-10-10) the game draws bands with the C++ body, so the High Hay was drawn at the plain
hedge's height in the game though MAPEDIT.24 made it tall. Fix: the same line in C++ (`height *= c.tall;`), the library
rebuilt with `tools/build_native.sh` (godot-cpp 10.0.0-stable) and committed. No other GDScript change since the native
body landed touches the bodies (`git log 0ac95a230..` on room_bands, side_kind_bands, room_hedges, terrain_facts,
map_elevation: clock laps, the room data cache and edge_steps, all outside the band body or covered by the test's
ground checks, which were green).

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 6325f9286 on mume-da/reds-ground (native/band_body/src/body.cpp, native/bin/libband_body.so)
Implemented: C++ band_thicket() honours `tall` as GDScript's does since bc98a2d48; libband_body.so rebuilt.
Validation: native_bands_smoke red before (56 of 60 bodies alike, 75 checks), green after (71 checks, passed);
native_fallback_smoke in the branch's gate.
Next action: look at the High Hay at Buckland's North-Gate (Behind the North-Gate of Buckland 3088 north, East of the
Bridge 97501 south, Old East Road 2679 south): with fast rooms on it is now drawn tall, as MAPEDIT.24 meant; before
this it was the plain hedge's height in the game (the C++ body ignored the words' height).
Blockers / unverified: nothing rendered.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
