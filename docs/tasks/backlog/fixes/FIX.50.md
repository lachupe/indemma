---
id: "FIX.50"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.50"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2302-2336"
closed: "2026-11-02"
---

# FIX.50 The Grey Havens' buildings drawn wide open, no walls, no roof (the Bakery, 1638, and most others)

## Current triage

Town roofs hand-classified, but open questions/classification/live view persist.

Evidence: ["TODO.md:2302 (live snapshot 2026-10-12)"]

## Night havens pass (2026-10-15, mume-da/night-havens)

Re-measured headless on origin/main 6a41807b8 (a probe over every room: RoomSky.look_sky_of(), MapBuildings.encloses()
and key_of(), shipped layers). The Grey Havens' buildings are roofed and lidded but for these:

- **Lighthouse Pub (1706, fp:e046ee459eb4), fixed.** FOOD_SHOP, "the famous bar under the lighthouse, buried under the
  ancient construction ... in spite of its location under sea level": CITY with no sun flag and no hand entry, so it
  drew under the open sky (one storey under Inside the Lighthouse, in tower:mume:7638052). Now a town-roofs hand entry
  (`environment: interior`, data/overlays/readings.json; tools/town_roofs.py HAND_ROOF so a rerun keeps it): roofed,
  indoors, a building with walls and a lid (key 1648, one building with the lighthouse room over it).
- **Warriors' Guild (1635) and Fishermen's Supply Shop (1730): left open, decided by their words**, not roofed as the
  2026-10-08 note proposed: 1635 is "the yard dedicated to the teaching of warrior skills", 1730 "This open area ...
  sails hanging here wavering in the wind ... outside like this". Both already stand in tools/town_roofs.py HAND_OPEN.
- tests/room_sky_smoke.gd holds 1706 roofed/indoors/enclosed and 1635, 1730 open (before: 1706 open, 244 town-roof
  rooms; after: 245, all roofed).
- Off-screen captures tonight (xvfb, shipped layers; /home/aza/mume/storage/captures-2026-10-15/night-havens/):
  off-screen-pub.png, the Lighthouse Pub walled and roofed (seen from inside, the lid cut away for the camera);
  off-screen-study.png, from the bridge 1764: the study beyond it stands as an open box, no lid.
- **Done in the second pass below: the Book Lined Study (1765) and the Crystal Chamber (17836) have walls but no lid.** Cause:
  MapBuildings.key_of() (tools/found_gd/rooms/map_buildings.gd, the `street` test) gives a group a lid only when one of its ways
  leads to a room under the open sky. The two stand in the hand stack stack:map:1765 (tools/place_by_hand/grey_havens.json),
  whose only way out is north to A Small Bridged Stream (1764), which the town roofs made roofed (A1, one of the six
  doubts above), so the group reads as "the middle of something larger". Map-wide only 7 lidless groups are of this
  shape (a group whose ways out all lead into an enclosed room of another frame: also the Lhun Valley Basement 987,
  Rivendell's Cleric Guild stack and Private Stair stack, Angmar's Burning Stakes and Guard House, Descending Stairs
  102851). Options: (a) **recommended**: open the bridge by its words ("A small wooden bridge spans a stream that runs
  between the two sections of the building ... The view is commanding ... the stream pours towards you out of a lush
  forest"): drop `environment: interior` from fp:38190124d9ab and move 1764 from DOUBTS to HAND_OPEN in
  tools/town_roofs.py; tried headless tonight, it gives the study and chamber their lid (key 1765) and changes nothing
  else drawn, BUT the space rules then split a new house `house:1764>1765#2` (the study and chamber) out of the
  rejected house:1764, which would nest the hand stack inside it again (the 2026-10-04 misplacement of this record), so
  it needs a `state: rejected` line for that id in data/overlays/spaces.json (and grey_havens.json) and a found.json
  refresh. Not done tonight: spaces.json is claimed by package "waters" (mume-da/night-waters), and found.json's
  refresh is its writer's. (b) a rule: count a way into an enclosed room of another frame as a way out (gives lids to
  all 7 groups, unseen; the basement 987 and Rivendell's 7-room stack want a look first). (c) leave as is.

## The study's lid, done (2026-10-15, second pass, mume-da/night-havens2)

- **A Small Bridged Stream (1764) is open under the sky**, by its words (option (a) above): its readings.json entry
  (fp:38190124d9ab) keeps the reader's bridge and drops `environment: interior`; tools/town_roofs.py moves 1764 from
  DOUBTS to HAND_OPEN. Headless: the bridge is open, and A Book Lined Study (1765) with The Crystal Chamber (17836) is
  one building with a lid (MapBuildings key 1765), still in the hand stack stack:1765 at 21,-80, the chamber over the
  study. The foyer's house (1763, 1776) keeps its lid. Held in tests/havens_block_smoke.gd study_lid_checks() and
  room_sky_smoke (1764 open).
- **No spaces.json rejection line: it cannot be written so that it holds, and it is not needed.**
  - The space rules now split the study and the chamber off house:1764 as a house of their own. Today's id for it is
    `house:fp:38190124d9ab>fp:e82937ab610d`, which found.json lists as retired, so the found tool's matcher names it
    `#2`. tools/found_gd/steps/found_tool.gd run() reserves every space id a shipped layer states that today's finds lack, a rejection
    included, so a line `house:...>fp:e82937ab610d#2` (state rejected) only moves the new space to `#3`. Three dry
    runs tonight: no line gives `#2`, a `#2` line gives `#3`, an unsuffixed line gives `#2`; each time the space is
    "added", unexplained. The found tool's own `reject` writes the same `#2` line, so it would hit the same thing on
    the next run. (Fixing the reservation for rejected ids touches SpaceRules.adopt_found_ids() as well, which is in the
    rules' source hash: not tonight.)
  - It is harmless. The layout loaded read-only with the dry run's .found/found.next.json in place of found.json (the
    space stored) has no such space. stack:1765 keeps both rooms, in place, with the lid; nothing else in the
    Armazac block moves (1761, 1762, 1763, 1764, 1776, 1777 at their cells).
- **found.json refresh (integrator):** `tools/found_refresh.sh --map=/home/aza/mume/adra.xml --dry-run` on this branch
  lists 9 entries, 3 unexplained, so the refresh refuses until they are accepted by hand (`found.gd review`, then
  `accept`):
  1. added `house:fp:38190124d9ab>fp:e82937ab610d#2` (the study and the chamber), UNEXPLAINED (above). Accept it.
  2. to 4. `house:fp:38190124d9ab` (A Grand Foyer): rooms 5 -> 2, its anchor now the bridge's north side, its evidence
     and skies; explained by the bridge's readings change.
  5. `tower:mume:7638052` skies; explained by the Lighthouse Pub's entry (the first pass).
  6. and 7. `mume:11336977` (Anduin River under the Ferry, L-2b) found and moved, UNEXPLAINED. These come from
     night-waters' ferry (FIX.113), not from this record.
  8. sky `fp:38190124d9ab` roofed -> null (the bridge); 9. sky `fp:e046ee459eb4` null -> roofed (the pub). Both explained.
- Look at: A Book Lined Study (1765) and The Crystal Chamber (17836) from outside (a roof now), A Small Bridged Stream
  (1764) (open, its rails), A Grand Foyer (1763).

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2302–2336

- **FIX.50 The Grey Havens' buildings drawn wide open, no walls, no roof (the Bakery, 1638, and most others)** (F H · U H · I M · C S) *the user,
  2026-10-03*. The cause: it is CITY terrain with no sun flag at all, and `SkyRule.indoor()` (`tools/found_gd/rooms/sky_rule.gd:199`)
  roofs a CITY room only when MMapper says NO_SUNDEATH, so it falls to the open sky. Yet it is plainly a building: its
  words speak of a counter and the biggest bakery in Harlond, and it has the FOOD_SHOP mob flag. This is the
  proofreading's accepted class A1 (CITY rooms with no sun flag, shops, offices, bedrooms, become roofed rooms; 597
  rooms, archive: proofreading/review.md (git tag docs-archive-2026-10-21)), not fed in yet (archive: tasks/heavy-work/TASK.md (git tag docs-archive-2026-10-21) tasks 0-2; FIX.41 waits on the
  same). Feed A1 in for every city, the Grey Havens included, rather than a hand entry for 1638; as a cheap first step,
  treat a CITY room with a shop or guild mob flag and no sun flag as indoors unless its words say open air (A3 stays
  open). Count headless how many rooms change and which cities, then look at 1638's neighbours along Small
  Cobblestone Street (with FIX.49's Dusty Hall next door).
  **The user again, 2026-10-03: "most rooms lack roofs".** In the Grey Havens 112 of its 113 CITY rooms have no sun
  flag (one is NO_SUNDEATH), so every building there draws open; the Bakery is one of many. Do this before the
  placement fixes FIX.49-56, which all need the buildings roofed to read right. Streets, squares, gardens and the
  rampart road stay open; the A1 list (or, failing it, the words: shop, hall, house, inn, library, room, chamber,
  guild, temple, a counter, a bed) says which rooms are buildings.
  **Done 2026-10-03** (P2 town roofs): 245 rooms written as hand entries `environment: "interior"` in
  data/overlays/readings.json (tools/town_roofs.py; notes tagged "A1" for the 241 of the proofreading's class A1, all
  of A1 but the 158 rooms read under rock, and "town words" for 4 more), the Grey Havens 57 (1638, 1697, 1741, 1648
  among them; tests/room_sky_smoke.gd). Unverified by a picture. **Open question for the user:** six A1 rooms are
  roofed as A1 says but may want a roof without walls, or are a way through a wall: 1764 A Small Bridged Stream,
  101442 An Ivy Covered Portico, 3855 Under the Wall, between the Gates, 3874 Jester's Corner, 104156 At the Last
  Pavilion, 111190 On a Balcony over the Bruinen. The Blue Mountains, Ost-in-Edhil and other halls under rock (A4/A5)
  get no line here.
  **Post Office (1751, Forlond), the user 2026-10-04:** "doesn't have a roof, it should ... may be not, it's a tower
  without a roof, right?" From its words it is an ordinary building (a post office, letters piled everywhere), so it
  gets a roof; the room up from it, On Top of the City Wall (1750), is a small open stone platform about ten feet square
  on top of the city wall, so that one stays open, on the wall, not as a roofless tower over the office.
  **Checked 2026-10-08 (branch walls, headless over 37 towns, 2,011 town rooms; pictures in
  /home/aza/mume/captures-2026-10-08/walls/):** of 740 roofed town rooms 519 wear a lid; in the Grey Havens every one
  does (Harlond 55 of 55, Forlond 22 of 24: the Book Lined Study 1765 and the Crystal Chamber 17836 have no way out
  under the open sky). Left open with a building's name, CITY with open sky, 27 map-wide; in the Havens the Warriors'
  Guild (1635), the Fishermen's Supply Shop (1730) and the Lighthouse Pub (1706, under the lighthouse): hand entries
  `environment: interior` as the A1 rooms got (the Havens' place worker). The 221 roofed rooms with no lid are by
  MapBuildings' own rule: 118 in groups over `house_max_rooms` (Rivendell's Last Homely House 43, the Black Square's
  fortress 46, Tharbad 20, Fornost's Long Hallway 9), 103 in groups with no way out under the open sky (question in U).

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens2: the study's lid done (the bridge 1764 open), no rejection
line (see the second-pass section). Look at 1765, 17836, 1764 and 1706. found.json refresh by its writer: accept the added
`house:fp:38190124d9ab>fp:e82937ab610d#2` by hand. What waits after that: the U questions (the five other A1 doubts,
the groups with no way out under the open sky).

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens (worktree .claude/worktrees/da-night-havens). Done: 1706 roofed
(hand entry), 1635/1730 decided open, room_sky_smoke extended. Look at: Lighthouse Pub 1706 (under Inside the
Lighthouse 1648, Harlond) from inside and from the jetty. found.json needs its refresh for the new sky of 1706
(tower:mume:7638052's skies): `tools/found_refresh.sh --map=/home/aza/mume/adra.xml` by its writer. Next action: option
(a) for the study's lid once spaces.json is free (the night section above), then the U questions (the six doubts, the
groups with no way out under the open sky).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
