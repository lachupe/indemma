---
id: "B.6"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "B.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5281-5360"
closed: "2026-10-29"
---

# B.6 Place readings

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5281–5360

- **B.6 Place readings** (pr-1; branch place-readings, which holds worktree-agent-af4735cc1a879ce8a merged with main):
  READ, the user's word of 2026-10-07 ("finish it"): all 44 places of the block (284 rooms; the dry run's three and 41
  new), one reader, one pass, each held by the tool's check. **State 2026-10-08: six layouts and ten skies are on
  main and tested; nobody has seen the block-2 places or the chasm drawn; the rest of the proposals are drafts
  nothing loads** (the paragraphs below are in the order things happened; "On main, held and tested" has today's
  state). The drafts: (`data/overlays/drafts/place-readings.json`: 103 rooms of worked stone, 23 skies; `drafts/place-readings/<place>.json`:
  five layouts with a way along the ground; the dry run's two variants in tests/fixtures).
  `archive: tasks/place-readings/RESULTS.md (git tag docs-archive-2026-10-21)` is the table a place with a recommendation (apply 6, needs a look 11, do not
  apply 10, nothing to apply 17); DESIGN.md's section 11 is the run. Raw: /home/db/mume/storage/readings/place-readings/.
  **Skies, 2026-10-07 (branch sky-changes; the user saw the trial's before and after pictures and took the
Landed 2026-10-07/08: ten skies in seven places shipped as hand entries in data/overlays/readings.json; block 2's 17 readings and the chasm's third design pushed to main; the desktop's held-and-tested run (landing 30768610, counts of elevation_smoke and ledge_smoke); open parts kept; history in docs/history/todo-done-2026-10.md
  Narrow Passage (the valley is not found anew: same 30 rooms, same anchor). Whole map before and after: 13 rooms
  differ, all in those places; no space appears or goes. HELD BACK: (a) the log hut (`inside-the-hut-11187317`, three
  rooms underground to roofed): it becomes a building in the world on 2x3 cells where the baked land holds a level
  footprint of 2x2, and it does not draw right on today's land: the Sleeping Quarters' cell (460,-60) is a mountainside
  falling 5.7 under the floor, its east wall's foot stands 3.46 over the land (ground audit, class a) and the room
  shows as a tall block on the slope; the hut's floor (57.79) is 1.93 under the baked footprint's level (59.72).
  It waits for the next world bake (the user, 2026-10-07: no bake changes while the layout is not final): write the
  three entries (mume:4022231, mume:1160025, mume:14420684, `sky: roofed`), found run, accept, bake-input, bake, then
  measure again. Its Kitchen and Sleeping Quarters are CAVERN and TUNNEL by terrain and drew with cave walls in the
  trial's picture: a look wanted too. (b) the ice cave (`crack-in-the-mountain-wall-5358887`): underground it is drawn
  as a squared stone room with an arched doorway, a built hall, not ice or rock. (c) the abandoned hut's cellar and the
  mountain cabin's cellar: the reading itself says do not apply, a cellar is not a cave (design question 9). (d) the
  troll hole: the stated sky splits its cave. WAITS FOR THE NEXT BAKE, nothing else: the hallway's footprint in
  found.json's `bake` section went from 4x2 cells to 2x2 (`found bake-input` restamped the section, the bake's input;
  the baked land is as it was and holds the wider level patch, on which the cave mouth is seated within 0.3). The
  worked-stone lines (masonry) are not decided and not shipped.
  **2026-10-08 (branch found), through tools/found_refresh.sh:** the private tomb's four rooms roofed to underground
  (`private-tomb-12401207`: only those four differ on the whole map, in their sky) and the Redhorn Pass Watchtower
  underground to roofed (`a-twisting-tunnel-16490480`: the rules' cave holds 50 rooms for it, the Pandora layer keeps
  the room in the cave's frame; only that room differs, in its sky). Both readings' hashes restamped. Unseen.
  **The found tool's check, looked into the same day:** `found run` ends "the migration check FAILED, 3 differences"
  (fit answers, fingerprint, moved) on untouched main: it is 2.22's open guard item, not staleness and not a fault in
  the data. The tool lays its reference out under the rules' fresh ids (`adopt_ids` off), where a hand's statement
  written under a stored id does not bind: the rejections of `house:1764` (spaces.json) and `keep:mume:8041985`
  (pandora.json) and the statements over three more places; 46 rooms in five places differ, the same lines before and
  after this landing. The load paths agree (found_equivalence_smoke). The run still writes its diff, and accept works.
  **Walked by the user 2026-10-07** (trial checkouts try-place-readings, try-place-readings-2): apply the orc mine,
  the Dwarven hall (without its fourth way) and the catacombs valley (Terrace to Flat Terrace raised to 4.6 if the
  place stays sound, Wide Stairs to Raised Dais kept at 2.3): landed 2026-10-07 (4a0a1778; ledge_smoke's count
  1192f64b). Block 2
  (the Redhorn and Dunland, 17 places, archive: tasks/place-readings/RESULTS-2.md (git tag docs-archive-2026-10-21)): the
  troll cave under the orc cave (natural-cavern-2486918; "Looks good") applied as walked (64524c97); the mountain path
  (471018) redone with the path at 0
  and the heights at +4.6 (as drafted a sunk path got a stretched masonry wall; 5c75a953), which the user has NOT
  seen in its redone form; its hole at 14150 is not placed inside
  the room yet. Open: the mine's third way up is a HIDDEN door ("rocks", 15577975 to 15884516): FIX.87, partly
  fixed; the chamber 13671, now a miniature in Rough Hills' cell (8ce109bd), stands level, so Mountain Bridge's climb
  down has no drop. FEAT.11 to FEAT.16 hold what else the walk raised.
  **Left:** (1) the user's decision a place, for the places not yet walked. (2) Applying what he chooses, as the six
  applied layouts were done: a layout wants a Pandora area for the place, the placer, the outside-rooms
  test on the shipped layer, the counts of elevation_smoke and ledge_smoke room by room, and a look in the game; a sky goes through the found
  layer's run and review, never by loading the draft; a `masonry` line is copied into a hand layer. (3) The design's
  questions 1 and 2 (does a bearing only MMapper's sheet gives move a room: it decides the burned forest and the
  blizzard) and 8 to 11 (a basis for `made`, a word for a cellar, a place entered from two sides). (4) The Dwarven
  hall's fourth way wants a hand's move: the middle Sloping Corridor (mume:15581701) up to the upper one
  (mume:3437136); laid along the ground, the rooms behind it would land in cells other rooms hold (the Back Cave),
  and the placer refuses rather than choose which gives way; someone has to say where those rooms go
  (`place.moves`), or the way stays a stair, as now. (5) A second reader on a sample, and the runner (DESIGN.md, 9),
  were not made.
  **On main since 2026-10-08 (the user: "Push 1, 2, 3, 4 on main. The rest of the readings we will process later"):**
  **On main, held and tested (the desktop, 2026-10-08, landing 30768610; CHANGELOG "The desktop's first landing"):**
  and none read again. **Left of these:** the user's look (the chasm from `mgoto 60190` down, the path at `mgoto
  mume:2903819`; the troll cave he saw in the trial); the chasm's known faults (DESIGN.md there; FEAT.16); and the
  next world bake: tests/world_surface_smoke.gd's `AWAITING_BAKE` names the four areas the readings added without
  one (mine-entrance-6255226, sloping-corridor-11747211, natural-cavern-2486918,
  path-on-the-slope-of-the-misty-mountains-471018), and the bake empties the list. **Later, by the user's word:** (6) the proposals that are not
  layout, which he has not looked at: worked stone (103 rooms in block 1, 118 in block 2; several of block 2's are
  burrows and dug earth, RESULTS-2.md says which) and skies (22 and 12 rooms; the log hut, the ice cave, the private
  tomb under the stone circle are the clear ones); (7) reading more of the map: 531 places have two rooms or more,
  278 of them a way up or down between their own rooms, 260 of those unread (Moria 1,372 rooms, Goblin-town 278, Dol
  Guldur 267 and the Barrow-downs 253 do not fit one reader; the Road to Tharbad 22 places, the Old East Road 19, the
  Lorien Surroundings 24, the Trollshaws 4 with 41 ways, Eregion 15 are the next blocks by count); in block 1 five
  of 18 such places came out with a way along the ground and three were worth applying, in block 2 three of 17 and
  one; before a bigger run a second reader on a sample, and the two decisions of the walk in the prompt (FEAT.14:
  the rise; a bearing only the sheet gives is weak).
  **2026-10-10, P3 (the user's answers that day, under Y's "P3's questions"):** (6) and the layouts' rest done or
  stopped: archive: tasks/place-readings/APPLY-2026-10-10.md (git tag docs-archive-2026-10-21). The four AWAITING_BAKE areas were baked on 2026-10-08
  (7a8b0ee0); the blizzard placed; the burned forest and the grey-tiled tunnel prepared for P6's bake; the alley waits
  for a hand's `rooms`.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the mountain block shipped (bakes 10-21..28)
