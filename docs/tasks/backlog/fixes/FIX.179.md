---
id: "FIX.179"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.179"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.179 — town_sides_smoke red on main: two town lids float (93651, 110069), one side with no way out left open

## Closing evidence

Closed 2026-10-25 by proof (1acbc52a1); the look was not done. Triage 2026-10-29 (critic-tickets D1-5).

## Goal and scope

`tests/town_sides_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache town_sides_smoke`), the same failure both times:

```
ERROR: FAIL Every town lid sits on its walls and over its rooms (2 do not): ["93651 Inside a Small Stone Building [house:mume:1258012] x1.00 rooms [\"93651\"]  W 1.30 N 1.30 E 1.30 S 1.30  gap 2.10 base 6.50 walls 4.40 thatch  [\"floats 2.10\"]", "110069 Elsurion\'s Chamber [keep:105226] x1.00 rooms [\"110069\"]  W 0.00 N 1.30 E 9.30 S 9.30  gap 2.35 base 4.55 walls 2.20 shingles  [\"over east 9.3
ERROR: FAIL No town leaves a side with no way out open (1)
test_support: FAIL, exit 1 (failed is set; 72 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/town_sides_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/town_sides_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- town_sides_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/town_sides_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh town_sides_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `9e0c11419` (Merge readings-p1-heights: the heights of the vertical ways' queue, 50 -> 17 (FIX.125 package 1) (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-ways): all three fixed (110069 after the coordinator's decision, below).**
- 93651 Inside a Small Stone Building, "floats 2.10": a real bug exposed by 9e0c11419, which raised 11579 beside it 2.5.
  MapRoof.fit() measured the neighbour's facing wall over the lid room's floor (FIX.103), so a neighbour on higher ground
  read 2.5 taller and lifted the lid to MAX_BASE 6.5 over walls 4.4. Fixed: a neighbour whose floor stands more than
  FLOOR_ABOVE (0.3) over the lid room's floor no longer holds the lid up (it stands against that wall). Base 4.55 now.
- "No town leaves a side with no way out open (1)": Guild Street (3896) south 218.5..219.0, the half of its south cell no
  library room covers since FIX.135 (1d2112b29). That stretch is the frame's ground by design since FIX.66b
  (381e5d7d2, needs-verification); TownEdges.open_sides() leaves such pieces (SideGaps.runs()) out. 0 open sides.
- **Open: 110069 Elsurion's Chamber (keep:105226), "over east 9.30, over south 9.30, floats 2.35".** Bisected on that
  line alone (first-parent, 2eec44c91..64dd9ba9b): first bad 6cc929383 (Merge readings-p3b-look-sky). MapBuildings.key_of()
  reads look_sky_of() since then, so the chamber, a half-scale room of the keep's miniature with a way onto the
  Ivy-draped Balcony (110070), became a house on a street with a lid of its own; a miniature's lid
  (LocalSpaceRoot.add_lid_for()) is laid at a whole cell's size and eave height over the room drawn at half a cell,
  where the window's own lids are fitted to rooms drawn smaller (MapWindow.lid_transform(), MAPEDIT.14). Needs a
  decision: fit miniature lids to their rooms as the window's are (LocalSpaceRoot, shared lid code), or keep the
  chamber out of the house rule. Not guessed.
- **Decided (2026-10-14, the coordinator under the user's rule to decide single rooms): fit miniature lids as the
  window's.** 9e5a532e0: LocalSpaceRoot.fit_lid() lays a realised miniature's lid with MapWindow.lid_transform()
  (height by the tallest room's scale_of() below 1, footprint fitted to the rooms' drawn rectangles), on the anchor's
  floor as the window draws it (the cluster's cells are the miniature's authored ones, whose storeys realised rooms do
  not keep: without that 31 lids stood a storey or two off). A miniature whose rooms stand in its own frame keeps its
  lid. The chamber stays in the house rule.

Closed 2026-10-25 by test: town_sides_smoke (every town lid sits on its walls and over its rooms; no town leaves a side with no way out open), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: b90a8fe8b (93651's lid, the FIX.66b open side) and 9e5a532e0 (miniature lids fitted, 110069) on mume-da/reds-ways (from origin/main 64dd9ba9b)
Implemented: src/runtime/rooms/map_roof.gd (a higher neighbour's wall no longer lifts a lid); tests/town_edges.gd (FIX.66b's frame ground is not an open side); src/runtime/world/local_space_root.gd (a realised miniature's lid laid as MapWindow.lid_transform() lays the window's)
Validation: town_sides_smoke alone on adra.xml: before FAIL (2 lids, 1 open side), after ok (349 lids, 0 off, 72 checks). quick_gate on 9e5a532e0 naming town_sides, buildings, local_spaces, space_shell, plain_roof, smial_roofs, elven_roof, wall_settle, mapedit_block: 16 of 17 passed, exit 1, the one red buildings_smoke on 6894, FIX.131's red already on main
Next action: look at 110069's lid (Elsurion's Chamber, keep of the Bees' Garden) and 93651's (Inside a Small Stone Building, against 11579's wall); the other realised miniatures' lids now fitted to their rooms (Rivendell's houses, the keep's) at a glance
Blockers / unverified: no picture; the map is /home/aza/mume/adra.xml of 2026-09-20, not checked on the ThinkPad's map
