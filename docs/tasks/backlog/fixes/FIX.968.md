---
id: "FIX.968"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.968 — Map tier: six reds new since v0.0.1 (kraken pin, geo_tool keys, eagle width, portal on water, sea floor waves, stacked ways)
## Goal and scope

The map tier on main f48e2e08aa (2026-12-06, 149 of 165, record in storage/gate-results/main/f48e2e08aa*.json, log
storage/tmp/indemma-gate-1824645/main-map.log) has eight reds that were green at v0.0.1 (976cdc6f7). Two of them
(discovery, ground_build: SCRIPT ERROR 'landmarks') were test drift after PERF.54 and are fixed on
fix/tests-landmarks-key. The six here are open; each first needs to be read as a game fault or a test that drifted
(drifted tests are deleted or brought to today, never bent):

1. animation_smoke: "the kraken is pinned to the Tripo kraken" fails; the record found is a hand clip map dated
   2026-10-06, and the floats/crawls and lashes/slams checks see nothing.
2. geo_tool_smoke: "query room has every key of the design" (area, at, chain, elevation, exits, frame, ids, kept, key,
   mmapper_cell, name, scale, size, spaces_entered, stale, why): some are missing.
3. notables_smoke: "a great eagle is not drawn as wide as a room": its width ratio reads 1.00.
4. rules_build_smoke: "No portal model stands on water": space:hidden-islet (Hidden Islet).
5. sea_colour_smoke: "a room of the sea's see-through floor reads the same calm waves" fails.
6. way_placement_smoke: "Every stacked pair's two ends stand at one point": 13 of 792 apart (106309/106307,
   106513/106512, 111727/111728, 112181/112174, 112193/112178, 112332/112333, 116245/38945, ...); may join FIX.795.

## Acceptance

- Each of the six is green on main's map tier, or its test is removed or rewritten as outdated with the reason here.

## Validation

quick_gate.sh with each test named (map tier); one full map tier record on main afterwards.

## Decisions and evidence

- Item 6 (2026-12-06, arch worker): a game fault, not a drifted test. In all 7 pairs the test names, the upper room is a cave-shell room
  and the lower is not: the upper's way down (placed_by linked, at its partner's spot) was seated by the shell on its own
  (`seated_by: shell`), and its way up below stayed. The shell carries a linked way down only when it seats the way up under it
  (bake/cave_shell/ways.py seat(): `carried`), so a partner outside the shell left the way down free to move. Root fix in
  bake/way_records.py shell_spots(): a linked way down whose way up is no shell room's keeps its spot (`keep_spot`: the hollow
  opens round it, its arrow alone is seated), its cut as the record says. Test: test_cave_shell_ways
  test_a_linked_way_down_over_a_way_up_the_shell_does_not_draw_stays_over_it. Branch feat/plates-follow-stairs (same code).
- Item 4 (2026-12-07 ~01:1x, arch worker, the user off for the night): a bake fault (the hut front at 17751:east is laid dry in the land
  stage; 17751's marsh sheet, water.json body 2178, is painted later over its pad). It goes in the one bake batch (the user: "one big bake
  as before"), not in nb1206z's resume. So fix/entrances-abutment moves only entrances_smoke onto CaveMouth.at_water(); rules_build_smoke
  moves onto it with the item 4 fix (it would fail the resume on the islet otherwise). Root-cause advice: <storage>/bake-model/switch/HIDDEN-ISLET-ADVICE.md.
- Item 4 cause and fix (2026-12-07, arch worker, adviser's call; branch fix/front-box-wet). The first reading above was wrong: no stage paints
  over the pad. The bake judged a front's box dry from the fine points inside it, the game from 25 samples over the box, edges included,
  each in its own classes.bin texel (ModelFooting.wet_points()). The 17751:east hut box ends 0.5 units into texel (505,1174), blue 255;
  no fine point lies in that strip, 5 of the game's 25 samples do. The same miss stands under 7 small laid rows (1122 W, 118302 N,
  118995 W, 12638 S, 17751 E, 3023 S, 877 W). building_fronts.box_wet() now reads the game's samples and texels (one rule, mirrored in
  facts.json building.front_row), so a front whose box the game reads wet is not laid there. Guard:
  tests/test_building_fronts.py reads every laid box as the game does. rules_build_smoke now asks CaveMouth.at_water(). Rebakes in the
  one bake batch; the Bake reshaping session reviews.
- Old red height_invariants (2026-12-07, arch worker; the Bake reshaping coordinator's call: A, not B, since ADR 0180 names the Fields
  of Combe as a village that must step): six built plates of Combe's two stepped miniatures (fields-of-combe, dirt-road) read 0.06-0.26
  off the land at their centre. Their rim is 0.98 units, the fine grid 2 units: none of the four points the centre is read from lies on
  the plate, so the land there blends the neighbours' steps, and the stage contract re-floored only non-built plates. Fix (branch
  fix/terrace-subgrid): surface_plates.centre_held() says whether those four points lie inside the plate; refloor_unheld_steps(), called
  by planes_faces_stage.contract() once the land is final, gives a stepped terrace room whose centre is not held the floor the land reads
  there, its plate f, its terrace step and its heights.json floor alike; a room the hand states (the terrace row's `held`) keeps its
  floor (ADR 0180). Fact row miniature.step_floor (owner terrace_steps(), the re-floor part of its rule).
  On the 12-06 bake: 78 stepped rooms, 74 not held, every one of the 15 off by > 0.05 among them, none held and off.

None yet. The eight reds already red at v0.0.1 (chasm, entrances, float, ground_edges, height_invariants,
sloping_runs, terrain, ways_ends) are not part of this ticket.

## Handoff / resume

Updated: 2026-12-07
Commit: fix/terrace-heights 8ee4064f39, landed in 9c186b2af7 (package nb1207e): the stepped terrace's floors reach heights.json; a room
lifted off its ground keeps its plane in a stepped terrace; a planes tile reads the lifted rooms as its own per-room input
Validation on 9c186b2af7: height_invariants_smoke plates off 0 of 18592, floors off 0 of 20328, stepped floors off 0 of 74;
stepped_refloored 15, plates_refloored 127
Next action: check the six reds of the map tier one by one on 9c186b2af7 (only the terrace one is shown here)
Blockers / unverified: the other five reds not checked on this bake

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 8ee4064f39 (12-07) planes tile fix for the terrace red; five other reds unchecked; ticket text is from 12-06
