---
id: "FIX.52"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.52"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2243-2287"
closed: "2026-12-12"
---

# FIX.52 Rooms up in a town stand beside their room instead of over it

## Current triage

Town upper rooms placed by rules/hand; unclosed contradictory/remaining world stacks belong in current queue.

Evidence: ["TODO.md:2243 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2243–2287

- **FIX.52 Rooms up in a town stand beside their room instead of over it** (F H · U H · I M · C M) *the user,
  2026-10-03*. In the Grey Havens every room reached by a way up must sit directly above the room it rises from; now
  MMapper has them one cell or more off to the side, all at z 0, so they land around the city. The user: apply it to
  the cities in general, **once, by moving the rooms** (a one-off batch written as hand entries in the shipped overlay
  layers with their evidence, as for FIX.49), **not as a rule in the code**. Counted from adra.xml (both rooms CITY or
  INDOORS, the upper room off the lower one's column): the Grey Havens 9 (1608→1709 Observation Post, 1611→1710
  Atop the City Wall, 1642→1703 Watchtower, 1672→1675 Seagull Reception, 1736→17876 Magicians' Meeting Room,
  1748→1749 Map Room, 1773→17877 Acolytes' Sanctuary, 119497→1768 Fishnet Reception, 110542→110608 Platform in a
  Treetop; plus 101441 over the Dusty Hall, FIX.49); 438 across the map (149 with no area, Moria 28, Old East Road 27,
  Road to Tharbad 25, Tharbad 19, Fornost 15, Rivendell 12, the Shire 10...). Limit the batch to real towns (the
  town names, CITY areas), and skip rooms already placed by a hand entry or a miniature. Move the upper room (and
  whatever hangs only off it, a further storey up or a room beside it on the wall) to the lower one's x,y one storey
  up; where two upper rooms would share one column, or the upper room is a wall walk running along several cells
  (Atop the City Wall), report them for a hand decision instead. Check headless that the ways still join and the
  minimap (MMapper's grid) is untouched. Read with 2.8 (stacked towers) and FIX.39.
  **Ways down too**, *the user, 2026-10-03, "again"*: rooms up **and down** must stand literally over and under their
  room, not beside it. Example: A Large Foyer (1649, 37,-90) has A Cluttered Observatory (1704) up, drawn east at
  38,-90, and A Vaulted Chamber of Stone (17870) down, drawn west at 36,-90; all three carry no area, so the count
  above (by area) missed them. Ways down between town rooms off the column: 453 across the map, beside the 438 up.
Grey Havens batch done 2026-10-03 (P1; 13 hand stack miniatures) and the other towns 2026-10-04 (tools/place_by_hand specs); history in docs/history/todo-done-2026-10.md
  Not moved: the Aftdecks (already over their Below Decks in their ships' miniatures); Valinor's 1803→1804 and
  1806→1807 (stacked by Valinor's own layout); **open question**: 115631→115632, Tol Eressea Wharf Reception, whose
  column over the inn is taken by the Court of Chimes (1806) on Valinor's upper storey.
  - Open questions: (1) Street and passage rooms with a room over or under them were left alone, as told: Rivendell's
    Stairway (8050) under the Observatory, the Place surrounded by White Statues (105081) under Asclepius' Refuge, the
    Blue Mountains' halls (Felak-Azan 14 over Fenuln's Hall, Dum Khazdul 51 under the Ironworks, Barazinbar 72,
    Zirakzigil 119449, Durin's Hall 102655 over its stairwell group), Valinor's Great Square (1834) under Mindon
    Eldalieva and the Court of Chimes (1806) under the Great Tower: may a wall walk or a hall's upper room be lifted
    over the street (as Lorien's wall over the Path by the Gates now is, 21957's stack), or should these get a hand
    design? (2) The Great Library (8053) is the entrance of the Last Homely House's keep, so its Istari Council Room
    (103727) is still on the keep's storey 1; stacking it dissolved the keep. (3) Tied to rule spaces across frames,
    not moved: Rivendell's Patio (8062) and Naril's rooms, the Hunter's Guild (115621) inside the Courtyard house, the
    River House, the terrace group off the Courtyard (8014), the path over the Bruinen (111190); Tharbad's
    Illusionist's House (11493), inside the rooftops' tower that holds the Old Tower Street; Dwaling's village square
    (its compact miniature keeps MMapper's jump north of the Fish Market: a hand layout of the compact?); Bree's
    Westhill (30 rooms, two of them would land on Hill Road) and the Seer's Lodging (its house is the instance
    instance_cache_smoke and reach_preload_smoke test with). (4) Outside the towns: the Ruined Inn's loft (118617,
    its only neighbour is outside its instance), the Hall of the Assassins' nook (11639, inside a rule keep with a
    fallback), the wagon under the Confined Clearing (115109, a four-way forest room), and the Silent Tunnel's Hidden
    Room and Moria's Cistern (9464, 37480: their pandora hand positions would go stale) were left. (5) Dense Bushes
    behind a House is now over the Sand Pit, but its way back is west, which no longer meets.
  **Counted 2026-10-08 (branch walls, the layout as loaded):** 62 ways up or down between two rooms of one town still
  end off the column: Tharbad 19, Rivendell 14, the Blue Mountains' halls 11, the Shapers' Board (Valinor) 9, and 9 in
  six small places; the Grey Havens, Forlond, Bree and Fornost (1) are clean. They are the cases the open questions
  above list (street and hall rooms, the keep, rule spaces across frames); nothing to do without the answers.

## Handoff

### 2026-10-15, night-ways (branch night/ways): no change; the open questions stand

The town batch was done in October (hand stack miniatures, tools/place_by_hand specs). What is left is the list of
open questions above (street and hall rooms with a room over them, the Last Homely House's keep, rule spaces across
frames, the few outside towns), each a hand decision, not a rule: the user said "once, by moving the rooms ... not as
a rule in the code". The executable queue for every up/down pair drawn beside rather than over is now
tests/vertical_ways_smoke.gd's golden (tests/golden/vertical_ways.json, category `beside`: 239 pairs map-wide on
adra.xml, 2026-10-15, towns and open country together; print them with `--queue`). Nothing to do here without the
answers; kept open.

## Decision 2026-12-11: closed, fix when seen

The user, 2026-12-11 (trackc-decide-1211): close; fix when seen. The towns named in October are stacked (Grey Havens 2026-10-03, the others 2026-10-04). The leftover pairs (street and hall rooms, the keep, rule spaces, outside towns; the 239 `beside` pairs of tests/golden/vertical_ways.json) are not decided as a batch: each is a hand line when a wrong place is seen in play, as the user's rule says (move the rooms, not a code rule). The five question groups above stay as evidence.
