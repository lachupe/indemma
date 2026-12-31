---
id: "FIX.2246"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The recount on the baked map finds no visible wall side, door or corner of an old kit"}
topic_plan: "self"
fast_check: "tests/test_retired_kits.py"
deep_check: "storage/topics/old-kits-1229/census.py on the baked world"
track: "House kit track"
landed: "a47be53f51d9 2026-12-30"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "e66ef8fe39bc", "verdict": "land", "source": "<storage>/topics/bugfixing-1230/review-355.md", "landed": "a47be53f51d9 2026-12-30", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2246 — Retire the old wall kits where a kit is chosen: every people and material resolves to house parts, no place falls back to assets/wallkits
## Goal and scope

Request: the user, 2026-12-29: "Most importantly - old wall kit still being in use"; "make them ALL use new kit ... RETIRE ALL OLD KITS"; "Both cave, city, cavern or house?"
Outcome: no wall side, door, gate, corner, pillar, rubble, shelf or stair in any room is drawn from assets/wallkits (except low_walls and eaves), assets/cavekit or assets/dungeonkit.
Depends on: FEAT.888 (new parts)
Constraints: ADR 0589 (Moria hewn, dressed, polished); no file is written under the old folders; one kit per face, houses never split.

Fact and owner: the wall kit of a face, bake/room_rules/wall_kits.py with data/props/wall_kits.json

## Acceptance

- Recounted on the baked map with storage/topics/old-kits-1229/census.py: 0 visible wall sides, doors and corners from an old kit, Moria included (6,834 before).
- The last loose pieces (pillars, rubble, raised shelves, stairs, gate rock and overhang) come from new parts; the dwarven session has them for the bake after.
- Pictures after the bake of a cave, a town house, a dwarven hall, an elven tree room and a Moria road show the new parts and no missing wall.

## Validation

tests/test_retired_kits.py, tests/test_wall_kits.py, wall_kits_smoke; then the recount and the pictures on the baked map.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request and evidence

Request: the user, 2026-12-29: "Most importantly - old wall kit still being in use"; earlier that night: "make them ALL use new kit ... RETIRE ALL OLD KITS". Measured counts, cause and split: storage/topics/old-kits-1229/PLAN.md (census.py, visible.py, OLD-KITS.tsv).

## 29 December: built, in review

fix/retire-old-kits-1229 @ 270c4a065c: 2,593 of 6,834 visible old sides converted (model on nb10 data, no bake yet); 4,241 left, of these 3,069 dwarven (own session). Storage: topics/old-kits-1229/KITS.md.

## 29 December: review mended

fix/retire-old-kits-1229 @ 0d8cec9535: one kit per face and record, houses never split, stairs and side pieces follow the people, mappings as rules. Model on nb10: 6,834 old visible sides, 2,695 gone, 4,139 left (dwarven about 3,133, natural cave faces 559, cut rock 322, earth 120). Goes on in feat/missing-house-parts-1229 (FEAT.888), which wires in the new parts.

## Note 2026-12-29

In work on branch fix/no-old-kits-1229 (worktree mume3d-hk-nokits-1229): census in storage topics old-kits-1229/NO-OLD-KITS.md, then retirement of remaining old kit uses. pickup refused: the record has no Acceptance bullets.

## Living wood design approval, 29 December 2026

User on the living-wood wall preview in House kit Rivendell — “Ow, nice. well, go with this concept”. Keep the sculpted bark, interwoven boughs and leaf details of 3cb32ec695 for the Wooden Foyer, Treehouse Hallway and Arcanum’s Branch, assigned by c92d22d25b. This approves the model direction only. Inspect the installed rooms after bake.

## Note 2026-12-29

29 Dec, user requests switching all sides. See [House kit inventory and recount](../../../plan/house-kit-inventory-1229.md), ledger 126f4df74a. On world-f63629d3 the corrected baseline is 6,705 exposed legacy sides touching 3,056 rooms, plus 214 low walls. The track retains low walls and eaves as a separate follow-up. Recount after the new side and cave-shell outputs are installed. Arch storage/topics/rv-outdoor-28/inventory/recount.py reproduced all 6,919 frame and edge pairs. Do not use the historical 6,834 figure as the denominator.

## Note 2026-12-30

Verified 30 Dec on published world-b57018b5, Git objects matched main df6f5363f5. Of 30,057 rooms, zero legacy wall side references and zero unresolved side keys. 177 low-wall sides remain separately with House kit. See storage/topics/rv-outdoor-28/dec30/check-b57018b5. This covers the baked side table only, not runtime props or visual quality.

## Note 2026-12-30

From the dwarven house-kit session, now in House kit's door scope: WaySeat.LEAF_OF (src/runtime/rooms/way_seat.gd:12, 56-70) still falls back to wallkits/mannish/door-leaf when the opening's shape does not match (way_object.gd:451; tests/model_seat_smoke.gd:9). No place where it shows is known yet. Goes with fix/dwarf-retire-probes-1229 after Bake 2.

## Note 2026-12-30

Built: fix/2246-seated-arch-leaf-1230 @ f6841fc6dc, 2 real entrances, four smokes green. Open: architect's review, picture of both doorways, landing gate.

## Note 2026-12-30

HOLD: the leaf was chosen by material and size, not by the rooms' words. 121459 is a rotten hollow trunk full of termites (121458: 'peculiar-looking decayed tree'): a tidy house door does not fit. 113334 is a treehouse twenty feet up, 'quite open', with a terrace, in a large beech; the hollow old tree model itself is to be checked. Both ways are doors in the map.

## Note 2026-12-30

General fallback handed over for landing: fix/2246-seated-arch-leaf-main-1230 @ f3f179c668, landing gate passed, no bake. The two trees themselves: MAPEDIT.1805.

## Note 2026-12-30

30 December. Recount verified against the three pinned blobs of world-237857c2 (3d11c681c17e). 30057 rooms, 3847 shell rooms, zero old full-height or shell-only sides and zero unresolved. 174 low sides in 11 frames, 158 elven and 16 earth. Three removed Rivendell keys need checking. Arch owns low walls, eaves, runtime fallbacks and the building recount. See docs/plan/house-kit-migration-1230.md and house-kit-inventory-1229.md. No deletion until client, export and shell audits pass.

## Note 2026-12-30

The user to the Moria session, 30 December: "Tell all sessions to stop using them, remove them everywhere", on the hewn walls (dwarven_hewn, dwarven_cut, cut_rock), after hearing that they are laid by the same wall kit code as the old and city walls. And: "Our goal, as house kit, is to eradicate city kits". Sent to all sessions. Not for the stopped package bake1230e.

## Note 2026-12-30

Hewn wall rooms before the removal: up to 2,035 (1,122 dwarven_hewn, 1,016 of them in Moria; 913 cut_rock), list storage/hewn-out-1230/rooms.json; rooms the cave shell draws are not taken out. Removal asked of the house kit session (bc410bdf); the Moria split asked of the architect.

## Note 2026-12-30

Hewn walls (dwarven_hewn, dwarven_cut, cut_rock), counted on world-237857c2: 2,035 rooms listed, 852 already drawn by the cave shell, 1,183 left, 991 of them in Moria's frame (Moria session with the architect), the rest in about 100 places (House kit). Way: cave shell for dug and natural rock, house parts where the words say built walls; the kit rules go last, when each place has its walls. storage/topics/hewn-out-1230 (count.py, by-frame.json, PLACES.md in work). Not in bake1230e.

## Note 2026-12-30

Study of the 326 hewn wall rooms outside Moria done (storage/topics/hewn-out-1230/PLACES.md): cave shell 113, built walls 151, touching a hewn neighbour or special 62. 76 rooms get cut rock only because one neighbour or building lends it by vote. Slices: 1 the vote never lends a hewn kit (fix/2246-hewn-vote-1230); 2 the 113 rooms into the cave shell; 3 the remaining built rooms by corrected readings; 4 the kit rules go last. About 171 further rooms carry dwarven cave-wall panels outside the shell and are not in this count.

## Note 2026-12-30

Slice 1 built: fix/2246-hewn-vote-1230 @ 1f6791cc28, no bake yet. A hewn kit is never lent by a vote; 67 rooms change (56 Fornost stone, 4 Bree stone, 3 old stone, 4 cave face), table storage/topics/hewn-out-1230/VOTE.md. Not to land alone: 5118, 5121-5123, 12817, 12819 are rock by their words and would become masonry until slice 2 (cave shell, in work on the same branch). test_side_kits still to run where the models are.

## Loose fittings leave the wall kit table, 2026-12-30

Decision of the Dwarven Kit architect (board 87ad89b4d31b, 21:11), after the user's order on the hewn walls (board cdb8ef7ab0d9): the loose pieces pillar, rubble, shelf and stairs stay as assets, but dwarven_cavern and old_stone no longer choose them through data/props/wall_kits.json. This goes with the later FIX.2246 replacement of the hewn walls, together with House kit; bake1230e, which holds the pieces (aeba1b6ee9), is left as it is. No more wall kit extensions. To check before and after: walking the stairs, supports, missing or doubled fittings. The pieces came in with 45239407fb; they are chosen in src/runtime/rooms/cave_kit.gd path_of and src/shared/map/wall_kits.gd.

## Note 2026-12-30

The user, 2026-12-30 (to the dwarven architect): 'This is nit only about hewn walls. Goal of the house kit was to replace city kit. All types of it. Cave system is supposed to replace caves, caverns and similar.' So the audit covers every path that lays city walls: fitted, ruined, cavern (about 171 rooms outside the shell), fallback and shared faces; built neighbours keep their architecture through house parts. The rock's own surface is FEAT.920.

## Note 2026-12-30

30 December, 22:55. Count on world-dbe85e8a (storage/topics/city-kit-count-1230): no baked side uses a file of assets/wallkits. Still laid room side by room side by the kit code: cut-rock panels in about 1,620 rooms (1,005 in Moria), house kit walls in about 3,250. Branch fix/2246-hewn-vote-1230 @ 8469aed085, for the next bake, in review: hewn faces outside Moria 226 in 86 rooms to 66 in 33 beyond the rooms moved into the cave shell; found.json needs a refresh. Still to do: the old kits' rows, fallbacks and models, 116 rooms with cave-wall panels outside Moria (proposals in hewn-out-1230/BUILT.md).

## Plan for the loose pieces 2026-12-30

House kit (board f5886da3e592): keep the loose pieces where justified and route them without the wall kit table during the later retirement, no separate bake. Dependency list and plan: storage/topics/loose-fittings-2246/PLAN.md. Nothing draws the shelf; stairs, rubble and pillar have callers. Nothing built yet.

## Loose pieces, first half 2026-12-30

Built on fix/2246-loose-pieces-1230 @ c7785151c8797928ab01cbd5958cfdb9dfa31340 by the Hause Kit Worker: LooseStone chooses rubble, pillar and stairs, the callers moved over, nothing should look different. In review, no Godot run yet. Second half (table rows, piece names, shelf files) waits for the branch that takes the old kits' rows out.

## Loose pieces, second half 2026-12-31

fix/2246-loose-pieces-1230 @ 76f83188f8187f39edeb29d156d7e89df1eba2b4, on top of fix/2246-old-kit-fallbacks-1230 @ 30cc504200: the two wall kits name no loose piece, the shelf nothing drew is deleted (agreed by bc410bdf; the House kit lead was asked and has not answered). In review; no Godot run yet; .uid files of the two new scripts and the warm list come with the first run. Rides the next common bake.

## Loose pieces reviewed 2026-12-31

Reviews (not the builder) on 76f83188f8: LAND, ready for a first Godot run (storage/reviews-1230/review-2246-loose-pieces.md). Its one suggestion is built: loose_stone_smoke now lays whole cave floors, tip 0ca9db9af6fb508e53b02df91915a6fc40523591, not run yet. Second look before the run asked of bc410bdf.

## Note 2026-12-31

31 Dec: hewn walls outside Moria: fix/2246-hewn-vote-1230 @ 5d03cfd007 ready for the next bake after review and mends (rooms move to the cave shell or to built walls by their words). Old kit fallbacks: fix/2246-old-kit-fallbacks-1230, being mended after review. Loose pieces: fix/2246-loose-pieces-1230. Hewn faces that remain are in storage/topics/hewn-out-1230/BUILT.md and REVIEW.md, so the ticket stays open.

## Note 2026-12-31

The user, 31 Dec: "Make old an exception. Only in the allowed places. Where they stand right now, and run the list of exceptions to zero". The list covers these walls too; work under FIX.1292, branch fix/1292-old-kit-exceptions-1231.

## Note 2026-12-31

31 Dec: fix/2246-old-kit-fallbacks-1230 @ a313432d16 is ready for the next bake: 19 of 21 engine tests pass, the other two are red on main as well (dwarven_hall fruit, way_object_rows 101335 south).

## Loose stone pieces: tested

Branch fix/2246-loose-pieces-1230 @ cc2b0bad8ff269ff3c692c78f870634556724bfe (on fix/2246-old-kit-fallbacks-1230 @ a313432d16). Nine of ten smokes pass: scripts_compile, architecture, place_envelope, region, kit_load, barrier_preload, warm_kinds at 527c924a41; loose_stone (708 checks) and wall_kits (5484) at the tip, after two test-only corrections. warm_kinds.json unchanged. portal_icons_smoke is red: no entrance on the map has the look ruin; feat/764-village-symbol-1231 @ c0ae124587, which shares only main dd87acf460 with this branch, is red with the same list. Not run on main itself. No landing gate yet. Rides the next common bake.

## Shelf kept; the icon test's red explained

Tip 5dfe525e61fc853c2a5c296b47e36c364a46df05: on the House kit lead's order the two shelf models, their maker and records are as on main; no kit or code names them. portal_icons_smoke is red because it asks for an entrance with the look ruin; the only one, 116704:east, went with FIX.2307 (878a4faaf8) in the release bake bb3aa63757, since the gem of the Fornost ruins is that way's front. Outdated test, no change on screen; correction proposed to the lead.

## Independent review 2026-12-31 · e66ef8fe39bc · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: e66ef8fe39bc
- verdict: land
- source: <storage>/topics/bugfixing-1230/review-355.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

What is left (the exceptions list to zero) goes on under FIX.1292, by the user's word of 31 Dec noted above.

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
