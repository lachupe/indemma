---
id: "FIX.1008"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1008 — Pack "wtf is happening": regressions and unfinished things from the 2026-12-08 acceptance round
## Goal and scope

The user, 2026-12-08 ~23:10, after the acceptance round (32 done, 25 skipped, 5 broken) and 43 new reports from play
(MAPEDIT.1373-1415, install 2d367134), verbatim: "Please, pack this tickets into a pack \"wtf is happening\" 🙂 There
are a lot of regressions and unfinished things. We have to debug and fix, i bet its bake and performance and other
issues piling up."

This record is the pack: debug by root cause, not ticket by ticket. Many reports likely share a few causes (landings of
2026-12-07/08: PERF.3 stand-ins, PERF.14 dressing, far rings, the bake package's sides/openings). First find the causes,
group the tickets under them here, fix each cause once, then verify the whole rooms.

The broken verdicts (reopened with the user's words by the acceptance apply): FIX.366, FIX.645, FIX.667, FIX.768, FIX.904.

## Tickets by what they show (first sort, by the words only)

### White, double or mixed walls (first suspect: FIX.1005, kit stand-ins keep a white material)

- [MAPEDIT.1383](../mapedits/MAPEDIT.1383.md): "and what is this set of walls? Thick, double. whitish"
- [MAPEDIT.1393](../mapedits/MAPEDIT.1393.md): "The kits are mixed here as well. one wall is white, the other gray"
- [MAPEDIT.1385](../mapedits/MAPEDIT.1385.md): "huge slab is back. to the north. It is also back in double - there are two of them. And none of them"
- [MAPEDIT.1391](../mapedits/MAPEDIT.1391.md): "Again, double room. sqaure slab instead or "rootdoor". dopes not open up"
- [MAPEDIT.1397](../mapedits/MAPEDIT.1397.md): "wtf is tha, really? Make it an instance may be then? south of it should be a house"
- [MAPEDIT.1409](../mapedits/MAPEDIT.1409.md): "this concrete squarew block as exit down is strange here. ladder would be better"
- [MAPEDIT.1410](../mapedits/MAPEDIT.1410.md): "wtf is this quare block again? The door is stickywebs"
- [FIX.1005](../fixes/FIX.1005.md)
- [FIX.768](../fixes/FIX.768.md)

### Stand-ins and fillers seen in play

- [MAPEDIT.1380](../mapedits/MAPEDIT.1380.md): "is this some kind of filler for the missing models now? I mean, agree, this is better then placing S"

### Broken ground, road on water

- [MAPEDIT.1384](../mapedits/MAPEDIT.1384.md): "what is with the ground, house in the eastern room. Why are there city walls, opening in the eastern"
- [MAPEDIT.1388](../mapedits/MAPEDIT.1388.md): "broken ground to the north. I guess it is a miniature with an icon? Still broken"
- [MAPEDIT.1390](../mapedits/MAPEDIT.1390.md): "again, broken ground under the huts. This time in an instance"
- [MAPEDIT.1394](../mapedits/MAPEDIT.1394.md): "i am swimming in concrete or rather road! But i am on a river!"

### Exits and doors: missing, broken, not opening, flicker

- [MAPEDIT.1373](../mapedits/MAPEDIT.1373.md): "there should be no walls to the south i think. Also there is some strange exit closing the door to t"
- [MAPEDIT.1382](../mapedits/MAPEDIT.1382.md): "doors are broken"
- [MAPEDIT.1389](../mapedits/MAPEDIT.1389.md): "same story, broken exit out. Also does not move on open exit"
- [MAPEDIT.1392](../mapedits/MAPEDIT.1392.md): "down and east (east??) arrows cross. The exit down is missing"
- [MAPEDIT.1396](../mapedits/MAPEDIT.1396.md): "north has a door. possibly secret, i dont remember"
- [MAPEDIT.1401](../mapedits/MAPEDIT.1401.md): "why is there double arrow?"
- [MAPEDIT.1402](../mapedits/MAPEDIT.1402.md): "exit south is completelly NOT drawn, even though it is there. may be without the wall,s but at least"
- [MAPEDIT.1403](../mapedits/MAPEDIT.1403.md): "this exit north is problematic to recognise from south. 9209 should not draw any walls for open exit"
- [MAPEDIT.1406](../mapedits/MAPEDIT.1406.md): "huge door west. would be ok, but it doesnt even open"
- [MAPEDIT.1407](../mapedits/MAPEDIT.1407.md): "also no opening for exit down"
- [MAPEDIT.1408](../mapedits/MAPEDIT.1408.md): "the hut to the north has no exit south. We need another model"
- [MAPEDIT.1412](../mapedits/MAPEDIT.1412.md): "when i stand in this room the door W N is drawn, see the screenshot and next ticket"
- [MAPEDIT.1413](../mapedits/MAPEDIT.1413.md): "but when i move west, the door disappears"
- [FIX.366](../fixes/FIX.366.md)
- [FIX.645](../fixes/FIX.645.md)

### Caves: covered or torn openings

- [MAPEDIT.1400](../mapedits/MAPEDIT.1400.md): "no exit down visible. caves cover exits almost completelly"
- [MAPEDIT.1404](../mapedits/MAPEDIT.1404.md): "the cave still has some tearing. may be we should not try to connect so thin sides? may be cave shou"
- [MAPEDIT.1405](../mapedits/MAPEDIT.1405.md): "exit west, and then another exit west in western room both do not cover the opening ion the cave. Th"

### Ladders, stairs, arrival spot

- [MAPEDIT.1376](../mapedits/MAPEDIT.1376.md): "the char lands in a bad spot after coming from down. Also the ladder is not attached to the bridge"
- [MAPEDIT.1379](../mapedits/MAPEDIT.1379.md): "would be nice to see the stairwell going down, not just the tip of it"
- [MAPEDIT.1381](../mapedits/MAPEDIT.1381.md): "broken ladder, souther room has exit up. it draws a ladder going all the way north, then up, then so"

### Instances, icons, entrances

- [MAPEDIT.1374](../mapedits/MAPEDIT.1374.md): "make the icon smaller a a bit more to the east"
- [MAPEDIT.1377](../mapedits/MAPEDIT.1377.md): "i think this will be a duplicate. This room is also south. Move likely better make it an instance"
- [MAPEDIT.1387](../mapedits/MAPEDIT.1387.md): "This does not loow like a battlement, has no exit down either. Why is it marked as a miniature btw? "
- [MAPEDIT.1395](../mapedits/MAPEDIT.1395.md): "not bad entrance! though a bit square on the edges, but looks ok. The wall it is at looks silly. Rem"
- [MAPEDIT.1414](../mapedits/MAPEDIT.1414.md): "please, remove this entrance icon. It is ugly"

### Sides, walls and roofs wanted or missing

- [MAPEDIT.1375](../mapedits/MAPEDIT.1375.md): "there should be some side / blocker to the west. ROck or something"
- [MAPEDIT.1386](../mapedits/MAPEDIT.1386.md): "THis room below got to have walls."
- [MAPEDIT.1398](../mapedits/MAPEDIT.1398.md): "it says opening in a stone wall. I see the opening, but not the wall"
- [MAPEDIT.1399](../mapedits/MAPEDIT.1399.md): "comooon, make this wall one wooden palisade and gate. as in the movie! override the bushes here"
- [MAPEDIT.1411](../mapedits/MAPEDIT.1411.md): "the roof should be there, still."

### Sound

- [MAPEDIT.1378](../mapedits/MAPEDIT.1378.md): "This room seems to have a water or even sea ambient sounds to it. There is no sea, there is just som"
- [MAPEDIT.1415](../mapedits/MAPEDIT.1415.md): "i guess we need ambient for the normal river, right now a sea ambient is used"
- [FEAT.564](../features/FEAT.564.md)

### Other

- [FIX.667](../fixes/FIX.667.md)
- [FIX.904](../fixes/FIX.904.md)
- [FIX.1006](../fixes/FIX.1006.md)
- [FIX.1007](../fixes/FIX.1007.md)

## Acceptance

- Every ticket above is closed, reopened with a cause, or moved under a named cause in this record.
- The user's next acceptance round on these rooms shows no regressions.

## Handoff / resume

Updated: 2026-12-08
Next action: after FIX.1005 lands, a capture pass of these rooms on main to sort them by cause.

## Decision 2026-12-11: stays P0 until every ticket is resolved or moved

The user, 2026-12-11 (trackc-decide-1211): "Keep P0 until all tickets are resolved or moved to other groups". The pack stays open at P0 as the one umbrella; it closes only when every ticket listed above is done or moved under a named cause or group. Plan unchanged: after FIX.1005 lands, a capture pass sorts the reports by cause.

## Capture

Room: unknown, ask the ticket's owner (a pack of regressions: each ticket grouped under a cause carries its own room).
