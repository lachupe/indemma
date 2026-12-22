---
id: "FIX.60"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.60"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2060-2121"
closed: "2026-10-16"
---

# FIX.60 Rebuild the dungeons of Tharbad as the Pandora map has them

## Current triage

Done 2026-10-15 (the user: "finish fix 60"). The placement landed on main 2026-10-05 (6cbeae5d, test follow-up
4b7ddd02); its check is now the `tharbad` case of tests/pandora_areas_smoke.gd (tests/pandora_case_tharbad.gd since
38ab6eed). Re-run on main e574c4e3 with --map=adra.xml: tharbad 64 checks ok, the whole smoke ok (643 checks).

Closed without the two items that were waiting:
- Step 6's TODAY | PANDORA pictures: the user, 2026-10-05, "may be later". They are off-screen renders, made only
  when the user asks for them; asking for them does not reopen this fix.
- A Storage Cave (11668) half a storey up by Pandora's z: kept as Pandora places it (a one-room reading, decided
  here rather than asked).
No "trapped/ground/look" residue is named anywhere in the source; any such case found in play is a new map edit.

Evidence: ["TODO.md:2060 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2060–2121

- **FIX.60 Rebuild the dungeons of Tharbad as the Pandora map has them** (F H · U M · I M · C M) *the user, 2026-10-03*.
  The user's 2015 Pandora map lays the dungeons under Tharbad out properly; place them by it with the existing
  per-area recipe (docs/terrain-pandora-plan.md, "the same recipe rolled out area by area", steps 1-6: a `place`
  block, `tools/pandora_place.py --area=<name> --draft --out=tests/fixtures/pandora_<name>.json --check`, a smoke
  modelled on `tests/pandora_warrens_smoke.gd`, `tests/pandora_outside_rooms_smoke.gd -- --layer=<fixture>`). Its
  output is generated data in `data/overlays/pandora.json`, so it fits the user's "positions as data". Measure first
  against what the game draws today (step 3). Step 6's TODAY | PANDORA pictures render, so they need the user's OK.
  Done with the towns pass's Tharbad package (archive: tasks/town-placement/DESIGN.md (git tag docs-archive-2026-10-21)), so Tharbad's streets (the
  skeleton) and its dungeons below agree; the dungeons' entrances stand under the rooms they open from (2.21).
  **Dry run, 2026-10-04 (branch fix60-tharbad), stopped at the open questions below.** The area `tharbad` is a draft in
  `tests/fixtures/pandora_areas_tharbad.json` (out of `data/world/pandora_areas.json`, where a draft must be listed in
  world.json's bake), matched into `tests/fixtures/pandora_match_tharbad.json`: 110 rooms (the sewers, the Tube, the red
  rooms and the Guild, the catacombs, the smugglers, the thieves' tunnels, the Assassins' halls), 98.2% high or medium,
  T1-T4 at high. `tools/pandora_match.py --area=tharbad --areas=tests/fixtures/pandora_areas_tharbad.json
  --pandora=/home/db/mume/pandora_map.xml --out=tests/fixtures/pandora_match_tharbad.json`, then `tools/pandora_place.py
  --area=tharbad --draft --areas=... --match=tests/fixtures/pandora_match_tharbad.json --out=tests/fixtures/pandora_tharbad.json
  --check`. The placer lays its entry over the keep of The Tube (keep:mume:6049569, all 110 rooms), the town
  `"layout": "named"`; the client then fits the dungeon under The Cellar ("fit under its anchor"): Entrance of the Sewer
  stands under The Cellar. Measured headless on those rooms (probe and logs: /home/db/mume/storage/
  worktree-probes-2026-10-04/fix60-tharbad): today 219 exit ends a step, 13 lines, 8 stairs to far storeys; Pandora 232,
  4 lines (Pandora's own, kept with reasons: Hidden Pit / Ascending Passage 5 cells apart, the Red Way's twisted east,
  the bridge's one-way drop), 4. Ways in and out, today vs Pandora, in town cells: Cellar to Sewer 15.8 vs 0.25; Illusionist
  to Corridor 15.3 vs 1.9; Muddy Cellar to the Long, Dark Corridor 20.0 vs 3.7; Dark and Damp Cave to Under the Tower
  3.2 vs 5.6; Catacombs to the Greyflood 9.4 vs 6.5. Not committed: the placement fixture and its smoke (no clean
  layout until the questions are answered). Step 6's pictures (TODAY | PANDORA, off screen) are owed.
  - Open questions: (1) Three rule spaces inside the dungeon (keep:mume:8041985 Hall of the Assassins, house:mume:7606722
    A Landing, house:mume:2856013 A Small Landing) are fitted by the client over Pandora's rooms (12 rooms in one place
    when held); rejected (probed in a layer) Pandora's places are drawn. Reject them in spaces.json (Map Editing), or give
    the placer a `place.rejects`? (2) Map Editing's stack of A Dark and Smelly Pool (stack:mume:8541907, the user's of
    2026-10-03: its three caves storey under storey in the pool's cell) stands where Pandora puts the thieves' tunnels
    (Deep Shaft, Dead-end Tunnel, A Dark Niche: 7 rooms in one place). Pandora draws the caves under the pool too, but
    half a cell aside and toward the tunnels: take Pandora's (reject the stack) or keep the stack and move the tunnels?
    (3) Only the Cellar's way down stands under its room; Pandora's dungeon is wider than the town's streets, so the other
    ways stand 2 to 6 cells off: accept them as crossings, or cut the dungeon into parts each under its own way in? (4) With
    the area the town's instance is drawn one cell further east and at 0.0333 for 0.0357 (all 118 of its other rooms move
    together; the same cells in its frame): pandora_outside_rooms_smoke fails until the placer can say `keeps` and
    `leaves` for one space (they overwrite each other today) and the shift is found. (5) /home/db/mume/pandora_map.xml
    (sha1 13b29d9f, 22,228 rooms) is not the file the shipped match was made from (8ce36dc8, 23,812): landing needs that
    file, or every area matched again against this one.
  **The user's answers, 2026-10-04 (to the Coordinator):** (1) drop the three rule places (keep:mume:8041985, house:mume:7606722,
  house:mume:2856013): Pandora wins; (2) Pandora's caves win over the A Dark and Smelly Pool stack; (3) "Keep oneways
  as they are (long jump without arrow, may be with a text like in moria) other entrances - keep them as is now, i'll
  take a look"; (4) the 2015 Pandora file is /home/db/mume/pandora_mume.xml (sha1 8ce36dc8, 23,812 rooms, with the
  secret doors' names): match Tharbad against it.
  **Placed 2026-10-05 (branch fix60-pandora; not landed, headless only).** The area `tharbad` is no draft in
  data/world/pandora_areas.json, matched against pandora_mume.xml into data/world/pandora_match.json (114 rooms with the
  pool and its three caves, 98.2% high or medium, T1-T4 high) and placed into data/overlays/pandora.json (97 by Pandora,
  17 derived, storeys -1..3); the dry run's two fixtures are gone. (1) the three rule places are turned down by the
  placer's new `place.rejects` (in the Pandora layer, so they go with the area's section); (2) Map Editing's stack of the
  pool is withdrawn from tools/place_by_hand/tharbad.json and spaces.json; (3) the four lines kept with their reasons,
  the other ways in stay crossings. (4b) the town's shift: "layout": "named" counted every room the town names, also
  those its own inn, towers, houses, Inner Yard and Warehouse hold, which widened its box two cells west and one south
  (1/30 for 1/28, a cell east); with the area's space inside the town, the placer now writes `taken_by` (`leaves`
  {"space", "inside": true}) and the town counts only the rooms that space took (LayoutPlacement.counted_rooms()); a
  space both left and kept gets both fields. Measured over the 114 rooms, main vs the branch: 207 exit ends a step or a
  stair vs 235 of 248; 15 drawn as a line vs 4 (kept); 8 stairs to a far storey vs 4. Ways in or out, town cells apart,
  without the area vs with: Cellar to Sewer 15.3 vs 0.3, Muddy Cellar to the Long, Dark Corridor 20.0 vs 3.7,
  Illusionist's House to The Corridor 15.0 vs 2.4, Dark and Damp Cave to Under the Tower 3.2 vs 5.6, Catacombs to the
  Greyflood 9.4 vs 6.5. tests/pandora_tharbad_smoke.gd (map tier). Step 6's TODAY | PANDORA pictures are owed (they
  render: the user's OK first).
  **The user, 2026-10-05:** step 6's TODAY | PANDORA pictures "may be later"; A Storage Cave (11668) half a storey up by
  Pandora's z is left as placed until then.
