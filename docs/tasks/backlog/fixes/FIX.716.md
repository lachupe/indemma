---
id: "FIX.716"
kind: "fix"
status: "done"
priority: "P2"
parent: "FEAT.272"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.716 — Ways up and down that climb nothing or go the wrong way (S1 census: 76 under 1 unit, 17 reversed)
## Goal and scope

A way up or down climbs a storey: its upper end stands over its lower end. The FEAT.272 S1 census
(`tools/ways_census.py`, findings in indemma-knowledge census/ways-2026-11-30, world of main f7930e849) found pairs whose
drawn floors break that:
- 17 reversed: the "up" end stands lower than the "down" end.
- 76 climb less than 1 unit (0 to 1). The census summary's 93 counted the reversed ones that are also under 1.

Of the 76, 63 are open land to open land, mostly drawn as code pieces (mesh 59). That is a way up a tree, stairs, a ladder or a hole
standing on level ground.

These are map or bake bugs, not rule questions (the Coordinator, 2026-11-30). S2 builds no rule on them. Parent: FEAT.272.
Likely owners:
- the elevation solve, for a way between two open rooms that MapElevation does not lift (planes, ledges; FEAT.74 owns the land's
  step between up/down neighbours);
- the space layout, for the in-space pairs (storeys equal with no floor offset).

Rise is the upper end's floor over the lower end's:
- heights.json floors on the world grid;
- within one space, a frame row's floor plus 4.6 a storey.

Pairs across two frames are not compared.

## Acceptance

- The census reports 0 reversed pairs.
- Every way between two laid rooms of one frame, or of the world grid, rises at least a step. RAMP (half a storey) is the measure
  to argue from, unless a hand floor states otherwise (a hand floor wins and is listed with its reason).
- Fixed at the source: the solve or layout rule that let the pair sit level. Never per-room height patches.

## Validation

`python3 tools/ways_census.py --world=<baked world>` before and after, plus the elevation unit tests of the rule changed.

## Decisions and evidence

Rows are `key kind drawn place_a>place_b rise` (the edge key is `a:dir|b:dir`).

### Reversed (the up end lower), 17

- 60210:up|60845:down hole mesh portal>portal rise -32.20
- 60833:down|60835:up hole mesh portal>portal rise -13.80
- 11709:up|116475:down stairs door portal>portal rise -9.20
- 60828:down|60846:up trapdoor door portal>portal rise -9.20
- 38078:up|38534:down hole mesh portal>portal rise -6.90
- 749:up|752:down hole mesh portal>portal rise -4.60
- 8547:up|8548:down slope mesh open>open rise -4.12
- 38190:up|111037:down trapdoor door portal>portal rise -2.30
- 21857:up|21858:down slope mesh open>open rise -1.65
- 102491:down|102492:up stairs mesh open>open rise -1.57
- 8425:up|22735:down tree mesh open>open rise -0.97
- 18761:down|18762:up climb door open>open rise -0.42
- 21952:up|21953:down rope_ladder door open>open rise -0.31
- 78448:up|78449:down ladder mesh open>open rise -0.13
- 7431:down|7457:up climb mesh open>open rise -0.10
- 110974:up|110976:down stairs mesh open>open rise -0.10
- 107546:down|107566:up ladder door open>open rise -0.01

### Climbing under 1 unit, 76

- 113236:down|113241:up hole door hidden>hidden rise 0.00
- 112516:down|113256:up stairs portal hidden>hidden rise 0.00
- 113229:down|113306:up stairs portal hidden>hidden rise 0.00
- 17772:down|17773:up stairs mesh miniature>miniature rise 0.00
- 7810:up|7811:down climb mesh open>open rise 0.00
- 9211:up|9212:down climb mesh open>open rise 0.00
- 11251:down|11252:up climb mesh open>open rise 0.00
- 13538:up|119696:down climb mesh open>open rise 0.96
- 15690:up|96013:down climb mesh open>open rise -0.00
- 16426:down|16444:up climb mesh open>open rise 0.00
- 21362:up|21363:down climb mesh open>open rise 0.73
- 21473:up|21474:down climb mesh open>open rise 0.00
- 117549:up|117550:down climb mesh open>open rise 0.38
- 2201:up|2202:down hole mesh open>open rise 0.00
- 3191:down|17342:up hole door open>open rise 0.00
- 4332:down|17750:up hole door open>open rise 0.35
- 5993:up|17771:down hole mesh open>open rise 0.00
- 9174:down|9175:up hole door open>open rise 0.00
- 3191:up|17342:down hole door open>open rise 0.00
- 117589:down|117592:up hole mesh open>open rise 0.00
- 117903:up|118101:down hole mesh open>open rise 0.00
- 119885:up|119889:down hole door open>open rise 0.00
- 17768:up|17769:down ladder mesh open>open rise 0.00
- 17769:up|17770:down ladder door open>open rise 0.00
- 18534:up|18548:down ladder mesh open>open rise -0.00
- 21922:down|119475:up ladder mesh open>open rise 0.00
- 78443:down|79965:up ladder door open>open rise 0.13
- 101674:up|101676:down ladder mesh open>open rise 0.00
- 14411:down|14424:up rope_ladder mesh open>open rise 0.00
- 21894:up|116574:down rope_ladder mesh open>open rise 0.00
- 7807:up|7808:down slope mesh open>open rise 0.00
- 7809:up|7812:down slope mesh open>open rise 0.00
- 16454:down|16472:up slope mesh open>open rise 0.00
- 5994:up|17767:down stairs mesh open>open rise -0.00
- 6561:up|6563:down stairs mesh open>open rise -0.00
- 6561:down|6562:up stairs mesh open>open rise 0.00
- 12590:up|12591:down stairs mesh open>open rise 0.00
- 14409:up|14410:down stairs mesh open>open rise 0.00
- 16350:up|17903:down stairs mesh open>open rise 0.28
- 17767:up|17768:down stairs mesh open>open rise 0.00
- 18106:up|18107:down stairs mesh open>open rise 0.00
- 96168:up|96169:down stairs mesh open>open rise 0.00
- 102650:down|102652:up stairs mesh open>open rise 0.00
- 110627:down|110628:up stairs door open>open rise 0.00
- 118092:up|118093:down stairs mesh open>open rise 0.00
- 6168:down|6169:up trapdoor door open>open rise 0.00
- 110975:down|110999:up trapdoor door open>open rise 0.10
- 619:up|762:down tree mesh open>open rise 0.00
- 3164:up|3165:down tree mesh open>open rise -0.00
- 6294:up|17831:down tree door open>open rise 0.00
- 8399:up|22647:down tree mesh open>open rise 0.00
- 16929:up|17190:down tree mesh open>open rise 0.00
- 18530:up|18823:down tree mesh open>open rise 0.00
- 21592:up|22494:down tree mesh open>open rise -0.00
- 21643:up|22498:down tree mesh open>open rise -0.00
- 98050:up|98051:down tree mesh open>open rise 0.00
- 98301:up|98309:down tree mesh open>open rise -0.00
- 98681:up|98691:down tree door open>open rise -0.00
- 113003:up|113010:down tree mesh open>open rise 0.00
- 118029:up|118067:down tree mesh open>open rise 0.00
- 118054:up|118069:down tree portal open>open rise 0.05
- 118069:up|118070:down tree mesh open>open rise 0.00
- 3157:up|3166:down water mesh open>open rise 0.00
- 6786:down|18161:up water mesh open>open rise 0.00
- 14640:down|14674:up water mesh open>open rise 0.00
- 110683:down|110719:up water mesh open>open rise 0.00
- 9757:up|9758:down winding mesh open>open rise 0.00
- 4815:up|4816:down climb mesh portal>portal rise 0.00
- 38151:down|102678:up climb mesh portal>portal rise 0.00
- 38152:down|102679:up hole mesh portal>portal rise 0.00
- 11636:up|93833:down hole mesh portal>portal rise 0.00
- 8020:up|101335:down slope mesh portal>portal rise 0.00
- 17518:down|95209:up slope mesh portal>portal rise 0.00
- 95209:down|95210:up slope mesh portal>portal rise 0.00
- 95210:down|95211:up slope mesh portal>portal rise 0.00
- 104156:down|111185:up stairs portal portal>portal rise 0.00

- 2026-11-30 night (Cities Icons; Coordinator approved the plan: fix at the floor source only, never swap an exit; frame rows as data;
  smoke as ratchet with reversed 0):
  - Measured on the game's own floors (tests/ways_climb_smoke.gd: a room's storey times Grid.LEVEL_HEIGHT plus GroundHeight.room_floor(),
    both ends in one frame, secret exits included): 1939 ways up, 19 go down, 44 climb under 1 unit. The census's 74 flat overcounted
    rooms that share a cell (619/762 In a Tree-top stand a storey over their land floor: `stand`, not `floor`).
  - Sources, per pair:
    - 27 inside spaces (instances, miniatures; 11 down, 16 flat): the frame's own layout (SpaceElevation), not heights.json.
    - 14 on the world grid between enclosed rooms (INDOORS, CAVERN, TUNNEL, CITY): bake/room_heights.py flat_clusters() joins a
      cluster through up and down exits as well as compass ones and gives the whole cluster one height, so a way up inside it climbs
      nothing. Fix: a cluster joins through compass exits only; an up or down exit leaves it, and the story's inequality orders the two.
    - About 20 on open land, all one cell apart: not in heights.json `unmet` (the story counts them met), so a later stage flattens
      them; 8 more lost to water (unmet `water`), 1 to a flat group. To trace next.

- Step (a), source found (probe on main, 2026-11-30 night): the 13 same-cell pairs are rooms of realised house miniatures (9175 A Hidden
  Cellar / 9174 Flimsy Hut, 6169 A Storage Cellar / 6168 A Cozy Bedroom, 117592 Mouldy Cellar / 117589 Rickety Residence, 2201 Below the
  Tree / 2202 At the Base of a Large Tree, 18106 River Inn / 18107 its Reception, 118093 Musty Old Attic / 118092 Logging Shed, 6562,
  79965, 102652, 110628, 110999, 18762, 107566). A miniature's own layout keeps MMapper's storeys, where both rooms of the pair stand on
  one z; the world's rules that stack a way up (RoomPositions.place_detached()'s group moves, place_cellars(), place_treetops()) run on
  the world frame only. Not all are cellars: the inn's reception and the attic have other exits, 2201 is FOREST.
  - Plan (Coordinator: one rule shared by the world's and a miniature's layout, no copy): take the stacking of a way up out of
    place_detached()/place_cellars()/place_treetops() into one function over a frame's cells (a pair one up the other on one storey
    within raised reach: the upper room's group, the rooms it reaches across sides without the lower one, a storey up onto free cells;
    a lone cellar or treetop is a group of one), called by the world (on its cells) and by layout_placement's miniature layout (on the
    miniature's cells, before take_hand_rect). A hand-placed room stays. Dry run: ways_climb_smoke same-cell pairs 13 -> 0; pictures
    of 9175, 6169, 117592, 2201.

- Step (a), source corrected (2026-11-30 morning; the Coordinator approved): the miniature layout DOES stack the cellars. found.json
  bake.levels gives each its storey: 9175 offset -1.913 under 9174 (+0.1), 6169 -4.6, 2201 -4.6, 117592 -1.006, 6562 -4.6, 110628 -1.823.
  It was the bake that dropped them. bake/miniature_levels.py does not write a stand below the room's solved plane (FIX.366's guard, "floors
  stay", ef1247a4d), and a cellar is always under its land, so heights.json gave cellar and hut one floor (9175 7.496 = 9174 7.4965). No
  shared stacking rule is needed. Fix:
  - The answer's `levels` row gains `storey`: MapLayout.storey_in_space(), the room's storey in its miniature less the entrance's, -1 for a cellar
    (tools/found_gd/steps/bake_answer.gd, data/schemas/bake_answer.json).
  - bake/miniature_levels.py dug(): a room on a storey under its entrance's writes its stand, though it is under its plane (dug under the land,
    which stays where it is: the room is not in `floors`). The FIX.366 guard holds for every other room. bake/spaces.py drawn_floors() uses the
    same predicate (lifted_off()).
  - Tests: test_miniature_levels test_a_room_dug_under_its_entrance_stands_under_its_land; test_side_compose test_drawn_floor_is_the_stand
    (a dug row).
  - Smoke (tests/ways_climb_smoke.gd): every way up between two rooms of one cell climbs a step at their scale (a check). The least rise is
    LEAST_RISE times the smaller MapLayout.scale_of() of the two. A miniature drawn at scale s draws its storey, its doors and the figure in it
    s times as high (MapLayout.realise(): the frame's basis scale), so a step is s times shorter there too. 1.0 at full scale is 0.22 in
    117589's house at 0.22, where a whole storey is 1.006. That is the climb as the figure there sees it, not a looser check.
  - Dry run (Python, main's inputs: found.json levels, heights.json floors as the planes; storeys rebuilt from the map as lay_out() stacks
    them):
    - 11 stands change, all cellars: 9175 5.484 (was 7.496), 6169 -0.303 (4.297), 117592 3.084 (4.090), 2201 -0.752 (3.848), 6562 7.072
      (11.672), 79965 8.930 (9.805), 102652 2.168 (3.172), 110628 2.962 (4.973), 110999 6.776 (7.664), 18762 7.001 (7.863; the reversed
      pair, now right way round), 107566 6.502 (7.523; reversed, now right).
    - 110719 Sunken Wreck is no change: its row is off_storey_rows()', not the solve's, and already stands at -4.6.
    - FIX.366's ten rooms unchanged: 102650/102651 3.1739, 119049 9.2578, 117590/117591 4.0903, 107545/107546 7.509. 101803, 117345 and
      109563 are no rooms of a realised miniature now (no levels row): untouched.
    - The 13 same-cell pairs: the 11 above come apart. 18106/18107 (stand +0.335) and 118092/118093 (+0.767) are lofts that already stand
      over their room: flat only under the unscaled LEAST_RISE; the scaled check passes them.
  - FIX.719's up/down plate pairs (Caves' census on main's world: 115 pairs, 44 joined by up/down): (a) separates 8 of them (9174/9175,
    6168/6169, 117589/117592, 2201/2202, 6561/6562, 102650/102652, 110627/110628, 107546/107566). The other 36 already stand their storey in
    heights.json `stand` (17767 12.97 over 5994 8.37, 762 30.18 over 619 25.58, 17190 over 16929, 6563 over 6561, 98051, 113010). Their
    plates are laid at `floor`, not `stand`: the plate pass, FIX.719's own part, not a floor solve.
  - Needs a found refresh (the new answer field; every package does one) and a bake. Pictures after it: 9175, 6169, 117592, 2201, and 101803 to
    show it stays.

- Step (b), storey floors keep the way's sense (2026-11-30, fix/ways-sense-716b, on (a)):
  - Source: story_begin()'s `enforced` holds only pairs of the land, so a way with an end off storey 0 is in no solve. story_floors() stands
    such a room on the ground at its rect's middle plus its storey, which may be under the plate of the room its way leads from. The game
    reads the bake's floor (GroundHeight.fine_floor() subtracts the storey that stand_height() adds back), so the probe showed 22735 In a
    Tree at 18.2 over 8425 Small Forest at 19.18, 14631 In the Tree under 14702, and 21953 Small Talan under 21952 Large Talan.
  - Fix: bake/story.py story_storey_ways(), run in story_finish() on the floors it reads. Every way with an end off storey 0 climbs its
    step (story_step()) in its sense. The end off storey 0 moves, away from the land only: a room over the land rises, one under it sinks; a
    room of storey 0 never moves; at most STORY_CAP a room. A way still short is unmet `storey_cap`. Test:
    tests/test_story_storey_ways.py.
  - Dry run (heights.json of main, 92 storey rooms, 72 ways with an end off storey 0): 8 move, 0 left short.
    - Rise: 22735 In a Tree +3.48, 14631 In the Tree +2.58, 21953 Small Talan +2.31, 117550 Top of a Huge Tree +2.12, 21363 Atop the
      Forest Canopy +1.77, 109014 Eerie Forest +0.91.
    - Sink: 102492 Partly Submerged Quay -4.57 (under 102491 Ancient Stairs, which is 4.35 under 98502: raising the stairs instead would
      break that way), 104071 Beneath the Dark Surface -0.35.
  - flat_clusters() through up/down (the plan's second half): measured on main's world, one pair is left in that class, 3157/3166 (Bottom
    of a Pond and Inside a Pond, UNDERWATER). It is a water pair, so it goes to step (c). The 14 counted earlier were mostly the miniature
    cellars (a) fixed.
  - Left for later and not storey ways:
    - 3191/17342 Old Forest: each leads down to the other (a map fault, a cycle; ticket it);
    - 14534/14537 (a HILLS room down to INDOORS 0.25): the open-land class, to trace;
    - 119885/119889 (caverns, one cell apart, 54.19 both): the open-land class.

## Handoff / resume

Updated: 2026-11-30
Commit: filed on feat/ways-census-s1-1130
Implemented: step (a) on fix/ways-stack-716a (a cellar's stand written under its land; the smoke's same-cell check).
Validation: none
Next action: take the reversed 17 first (one look each at the cause: the solve, a hand floor, or a layout storey), then the open-land 63.
Blockers / unverified: the census reads the s1129p world; recount after the next bake.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ad9f0d80e3 FIX.1032 room-above ways; bake/tools/ways_census.py exists; 17 reversed not re-measured
