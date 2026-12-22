---
id: "FIX.198"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.198"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.198 — python_unittests red on main: stale Pandora layer and fixture (sunk counts, fixed); two place readings behind the FIX.131 found refresh (fixed, the looks kept)
## Goal and scope

`python_unittests` (fast tier) is red on main 414237e1e with three failures (full run of 2026-10-15,
`/home/aza/mume/storage/long-6525a62f2/base-fast/python_unittests.log`):

- `tests/test_pandora_place.py` `test_layer_is_what_the_tool_writes`: "burned-forest-4862538: 9 rooms, 9 by
  Pandora ... data/overlays/pandora.json is not what the tool writes";
- `tests/test_place_reading.py` `test_the_stored_readings_hold`: "rooms: 'mume:6508520' is no room of the place"
  (antti-s-summer-cottage-near-warrens-874222, 15 problems);
- `tests/test_place_reading.py` `test_the_variant_layers_are_what_the_placer_writes`:
  "tests/fixtures/pandora_goblin-slopes.runs.json is not what the tool writes".

Owned paths: `data/overlays/pandora.json` (generated), `tests/fixtures/pandora_goblin-slopes.runs.json`
(generated), `data/world/readings/places/antti-s-summer-cottage-near-warrens-874222.json`,
`data/world/readings/places/bree-15286448.json`.

## Acceptance

- `python3 -m unittest tests.test_pandora_place tests.test_place_reading` passes (52 tests) on the map
  `/home/aza/mume/adra.xml` (unchanged since 2026-09-20), every check kept, and test_readings_places with it.

## Validation

`python3 -m unittest tests.test_pandora_place tests.test_place_reading tests.test_readings_places`: green (was 3
failures); the whole Python suite 769 OK; `tools/place_reading.py restamp --list`: 0 readings fail their check.

## Decisions and evidence

Bisected with `git bisect run --first-parent` 2eec44c91 (good) .. 414237e1e, matching each failure's own line.

**1. The Pandora layer and the goblin-slopes fixture: stale, superseded by c1ec596bc (FIX.132).** First bad on
main's first-parent line: 0d7b3714b (the merge of `opencode/fix-132`); inside it c1ec596bc ("FIX.132: the Pandora
smoke's reds on main were superseded expectations"), its parent green, it red. FIX.132 made `tools/pandora_place.py`
write `sunk` (the rooms a `place.runs` ledge sinks) for areas without `place.slopes`, so `raised` + `sunk` counts
every room off its storey, and re-ran only `--area=blizzard`. Three more shipped areas and one variant fixture
sink rooms the same way and were not re-run. Re-running the tool changes exactly one line each, the count:
`burned-forest-4862538` `"sunk": 1`, `mine-entrance-6255226` `"sunk": 3`, `the-grey-tiled-tunnel-1003782`
`"sunk": 1` (pandora.json), and `"sunk": 16` in `pandora_goblin-slopes.runs.json`; no position, size, elevation or
space changed, so nothing drawn changes and found.json (which hashes statements and positions, not
`pandora.areas` numbers) needs no refresh. `catacombs-valley`'s fixture was already current.

**2. Two place readings: stale since 95ccf8ac1 (found refresh after FIX.131) -- fixed, the looks kept.** First bad
on the first-parent line: 89eeaaf49 (a merge of main into `claude/feat-26-room-details`); bisected inside its second
parent (merge-base b00f97edf .. 38517b198): 95ccf8ac1 "found: refresh after FIX.131 (12 entries accepted by
hand)". That refresh deliberately moved rooms between spaces; no key changed, every room still exists:

- the Bear Market cellar (113256, building) takes the Free Peoples' Roleplaying Board house into its own, so
  **General (mume:6508520)** and **Bear Market (fp:e6b136c9f5bf)** left `special:mume:874222` (reading
  `antti-s-summer-cottage-near-warrens-874222`, 41 -> 39 rooms);
- the cave-bear pattern split the **Grand Hall of Eriador (fp:d3b929475673)** and the **Palatial Bedchamber
  (fp:88e955f89e76)** from Bree's patch as a 2-room house (reading `bree-15286448`, 143 -> 141 rooms). The test stops
  at the first failing place, so Bree's failure is hidden behind Antti's.

Decision (the coordinator, 2026-10-15, under the user's standing rule of 2026-10-14 not to ask about single rooms
but to decide and keep them from breaking tests): **option (1)**, keep the user-approved looks (batch P3b-look,
2026-10-10) and re-key them to readings of the rooms' new spaces, so nothing drawn changes. Done:

- The two readings brought to their places (the patch first kept in
  `/home/aza/mume/storage/fast-reds2/FIX.198-readings-after-fix131.patch`): the departed rooms' rows, ways, openings
  and the level quote that was only Bear Market's taken out, rows in the bundle's order, the ways into the departed
  rooms written as openings, a doubt saying what was edited and where the rows went; `bundle_hash` restamped.
- Two place readings for the new spaces, **assembled by hand, no new reading commissioned**, stored with
  `tools/place_reading.py store` (they pass its check):
  - `cafe-francais-8c1dde990f71` (`house:fp:8c1dde990f71`, 6 rooms): General's and Bear Market's rows as the
    2026-10-08 reading wrote them (levels made relative: General 0, Bear Market -1; was -1, -2), its way Bear Market
    up to General; Cafe Francais, The Hall of Small Changes and the two roleplaying board halls from their stored
    single-room readings (roofed, built, indoors; quotes their own words; the Hall of Small Changes indoors as a guess,
    its single reading saying open by context); every way out an
    opening; the doubts say so.
  - `grand-hall-of-eriador-7258631` (`house:mume:7258631`, 2 rooms): both rows as Bree's reading wrote them
    (levels 0, was 1), the way south to Entrance to the Westhill its opening.
- `data/world/readings/places_accept.json`: the three P3b-look rows' `place` re-keyed, nothing else:
  fp:e6b136c9f5bf Bear Market and mume:6508520 General to `cafe-francais-8c1dde990f71`, fp:88e955f89e76 Palatial
  Bedchamber to `grand-hall-of-eriador-7258631`.
- `data/overlays/readings_places.json` regenerated (`python3 tools/readings_places.py`): only those three rooms'
  `note` changes (the place's name); their `look_sky` stays underground, roofed, roofed. `readings_places_over.json`
  unchanged. The drawn look is unchanged.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commits named "FIX.198")
Implemented: pandora.json (3 areas) and the goblin-slopes fixture regenerated; the Valinor-boards and Bree readings
follow the FIX.131 refresh; two hand-assembled readings for the new houses; the three look lines re-keyed;
readings_places.json regenerated (notes only).
Validation: `python3 -m unittest discover -s tests -p 'test_*.py'`: 769 tests OK (12 skipped);
room_sky_smoke, buildings_smoke and found_fresh_smoke (`--map=/home/aza/mume/adra.xml`) green, so found.json needs
no refresh. readings_places_smoke is red with 11 masonry rooms not under the ground (The Noble Room, A Warg Pen, ...),
identically on the untouched base 414237e1e (run in a scratch worktree): not this change; FIX.154 (2b6ae1dee, on
main after this branch's base) fixes it. Quick gate on the branch.
Next action: none
Blockers / unverified: the two new readings and the edited ones are hand work from stored rows, not re-read by a
model; nothing drawn changes, so nothing to look at.
Proposed TODO / changelog text: "python_unittests green again (FIX.198): FIX.132's `sunk` count written for the
three other shipped Pandora areas and the goblin-slopes fixture whose runs sink rooms (numbers only); the Valinor
boards and Bree place readings follow found.json's FIX.131 refresh, the rooms it moved out (General, Bear Market,
the Grand Hall of Eriador, the Palatial Bedchamber) get hand-assembled readings of their new houses from the stored
rows, and the user's three look-only skies (P3b-look) are re-keyed to them: nothing drawn changes."
