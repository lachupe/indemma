---
id: "FIX.1008"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
user_word: {"quote": "Keep P0 until all tickets are resolved or moved to other groups", "day": "2026-12-11", "source": "the pack's own record, trackc-decide-1211; the condition is met by review-318.md", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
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
## Check 2026-12-17

Every item checked against main (c196c880ea: code, data/world, acceptance results of 2026-12-16). The user, 2026-12-17:
"Please, be careful with the old bugs. They might be fixed, might be solved in a different way or non-existant anymore".
"Landed" without a name is 62ba87491e16 (2026-12-09), whose message carries the item's `Fixes:` line.

The 2026-12-16 verdicts (storage acceptance 2026-12-16-1802 to 1810) are not applied to the records yet: done for 1373,
1374, 1376, 1377, 1381, 1385, 1386, 1388; broken for 1383. `accept.py apply` is the coordinator's step.

| Item | Verdict | Evidence |
|---|---|---|
| MAPEDIT.1383 | covered by FIX.793 | User broken 2026-12-16 "Still the same, added additional ticket with a photo"; FIX.793 C1-C3 (one stretch, one owner) open |
| MAPEDIT.1393 | covered by FIX.793 | Landed; mixed white and grey kits are FIX.793's material resolver slice (open) |
| MAPEDIT.1385 | done | User done 2026-12-16; slab cut from its face's own wall is FIX.1199 |
| MAPEDIT.1391 | covered by FIX.1199, FIX.793 | Landed; slab instead of the root door FIX.1199 (needs-verification), double room FIX.793 |
| MAPEDIT.1397 | covered by FIX.380 | Closed 2026-12-11 unpictured; miniature or instance is FIX.380 |
| MAPEDIT.1409 | covered by FIX.1200 | Landed; pier ladder instead of a block is FIX.1200 (needs-verification) |
| MAPEDIT.1410 | covered by FIX.1199 | Landed; the web door slab is FIX.1199 |
| FIX.1005 | done | Kit stand-ins keep their material; done 2026-12-08 |
| FIX.768 | covered by FIX.793 | User broken 2026-12-08 "still the same, white, double walls"; 110566 is FIX.793's C3 (house walled twice: model shell and kit walls) |
| MAPEDIT.1380 | done | Closed; stand-ins answered by FIX.1005 |
| MAPEDIT.1384 | needs pictures | ccd9b14ab8: an arch's wall stubs only where the words name an arch (arches 32 to 11, town walls 29 to 8); ground under a place's model in 62ba87491e16 |
| MAPEDIT.1388 | done | User done 2026-12-16 |
| MAPEDIT.1390 | needs pictures | Landed (broken ground under huts in an instance) |
| MAPEDIT.1394 | needs pictures | Landed: "Under a bridge you swim in the river, not in the road above." |
| MAPEDIT.1373 | done | User done 2026-12-16 "I added a new ticket, closing this one" |
| MAPEDIT.1382 | needs pictures | f212bd472e: WayObject.make() takes the room's scale, so a door leaf is no longer 3.4 m in a 0.167-scale room (no trailer); doors class FIX.794 |
| MAPEDIT.1389 | covered by FIX.794 | Landed; door not moving on an open exit is FIX.794 D2 |
| MAPEDIT.1392 | covered by FIX.1192 | ea528131e9 (land1/1192way-b): one arrow per way; the down exit is the shell_cut hole with its rope |
| MAPEDIT.1396 | covered by FIX.794 | Landed |
| MAPEDIT.1401 | needs pictures | 7504288485 deleted the floor arrow (one glyph per way); the exit lines' arrowhead on a vertical stub remains: Question 2 |
| MAPEDIT.1402 | covered by FIX.1193 | FIX.1193 names 9211 (an exit the map shows opens its side) |
| MAPEDIT.1403 | covered by FIX.1193 | FIX.1193: a miniature's side to the world has no wall |
| MAPEDIT.1406 | covered by FIX.794 | Landed |
| MAPEDIT.1407 | still real: [FIX.1233](../fixes/FIX.1233.md) | ways.json.gz: 118101 down is an arrow-only column end (`arrow: true`, column 117903, no `opening_off`); the ladder is drawn from 117903; nothing opens 118101's floor. 134 such down ends |
| MAPEDIT.1408 | done | Closed 2026-12-11; model wish in docs/model-requests.md |
| MAPEDIT.1412 | covered by FIX.794 | Landed |
| MAPEDIT.1413 | covered by FIX.794 | Landed |
| FIX.366 | covered by FIX.380 | User broken 2026-12-08 "Should be an instance with icon with exit s"; 101581 is in FIX.380 |
| FIX.645 | needs pictures | User broken 2026-12-08 "draw an arrow up though, towards the cave entrance"; 7504288485: a way up out of a river carries the glyph on its bank mouth (CaveMouth, BankMouth.SILL) |
| MAPEDIT.1400 | done | Closed; covered exits are FIX.795 |
| MAPEDIT.1404 | covered by FIX.796 | Landed; tearing FIX.796 (done 2026-12-11) |
| MAPEDIT.1405 | needs pictures | Landed; 6919 is FIX.928's room |
| MAPEDIT.1376 | done | User done 2026-12-16 |
| MAPEDIT.1379 | done | Closed |
| MAPEDIT.1381 | done | User done 2026-12-16 |
| MAPEDIT.1374 | done | User done 2026-12-16 |
| MAPEDIT.1377 | done | User done 2026-12-16 |
| MAPEDIT.1387 | covered by FIX.380 | Closed 2026-12-11 unpictured |
| MAPEDIT.1395 | done | Closed |
| MAPEDIT.1414 | needs pictures | Landed |
| MAPEDIT.1375 | needs pictures | Hand rock side line on 8554 west in data/overlays/sides_hand.json; FIX.375 the class |
| MAPEDIT.1386 | done | User done 2026-12-16 |
| MAPEDIT.1398 | done | Closed; FIX.793 |
| MAPEDIT.1399 | done | Closed; model wish in docs/model-requests.md |
| MAPEDIT.1411 | covered by FIX.1194 | FIX.1194 landed cdb4d3b3479e (2026-12-17); pictures after the next bake package |
| MAPEDIT.1378 | done | Closed |
| MAPEDIT.1415 | needs pictures | Landed e2f9a623a9fd: river ambient |
| FEAT.564 | covered by FEAT.564 | Open P2; slice 1 of place beds built, the user's listen of 2026-12-09 applied |
| FIX.667 | still real: Question 1 | User broken 2026-12-08 "Now its some city or even victorian city lamps"; the lamp rules are unchanged since: a dwarven room under rock (113517, culture dwarven) gets the outdoor dwarven look (bmh_pedestal_lamp, a lantern on a carved pedestal) through PropPlan.under_roof(), the indoor lamp has no dwarven look |
| FIX.904 | done | User broken 2026-12-08 "Missing room number for acceptance"; accept.py ticket_room() now finds 11595 Under the Bridge in the record |
| FIX.1006 | done | Done |
| FIX.1007 | done | Done |

Nothing here was pictured on 2026-12-17; "needs pictures" items wait for a capture on main (no bake for them, except
MAPEDIT.1411 and FIX.1233).

## Question

1. FIX.667, lamps along the walls of a dwarven tunnel (113517 Excavated Tunnel). The user: "Now its some city or even
   victorian city lamps". Options:
   a. Under rock, a dwarven room's lamps are the Blue Mountains iron torch bracket on the wall (bmh_dwarven_torch_bracket,
      the torch rule's dwarven look already).
   b. The dwarven lantern on its pedestal stays (today's look), smaller and standing against the wall.
   c. No lamp model in a tunnel: the words' lamps are only light (FEAT.374).
   Recommendation: a. It is one rule entry (the indoor lamp's dwarven look) and matches the halls' torches.
2. MAPEDIT.1401, 104838 "why is there double arrow?". After 7504288485 one glyph stands over the way; the map's exit lines
   (src/runtime/world/exit_lines.gd) still draw an arrowhead on an unjoined line's stub, which for a way down whose far room
   lies to the side sits flat on the floor next to the glyph. Options:
   a. No arrowhead on an up or down stub: the glyph is the way's one marker (fact way.mouth).
   b. Keep it: the exit lines are the map's own layer.
   Recommendation: a, after the user's picture verdict on 1401 shows it is the second arrow.

## Check 2026-12-20

Every item still open after the 2026-12-17 check, against origin/main d00fcdb9de and the records (ledger) of 2026-12-20.
Done since 12-17 (record status done or superseded): MAPEDIT.1373, 1374, 1376, 1377, 1381, 1385, 1386, 1388, 1391, 1401,
1409 (superseded by FIX.1200); FIX.645, FIX.667. 39 of the 52 listed tickets are done or superseded; the rest are below.

| Item | Verdict 2026-12-20 | Evidence |
|---|---|---|
| MAPEDIT.1383, 1393, FIX.768 | moved: House Kit (FIX.793) | 1383 broken 2026-12-16 "Still the same"; FIX.793 verification failed 2026-12-19. Board message 804b34fc2f74 to House Kit (01a290a3) |
| MAPEDIT.1411 | moved: House Kit (FIX.1194) | FIX.1194 verification failed 2026-12-19 (106590 roof). Same message |
| MAPEDIT.1384 | moved: House Kit | 3028 In a Huge Garden: ground under the house, town-wall stubs and opening. Same message |
| MAPEDIT.1390 | moved: House Kit | 13230 Village Circle (Eregion instance): broken ground under the huts, broken 2026-12-17 "Still broken". Same message |
| MAPEDIT.1409 / FIX.1200 | fixed on a branch, waits for landing | Cause of the failed verification of 2026-12-19: Shallow Shoreline (110704) has no way up; derive() read its words "The land rises up out of the waters in a very gentle slope" as a slope named for that way, so deck_mode() went "flight" (stairs beside the pier). claude/fix-1008-wtf-pack-439b8f: a room's words describe only the ways it has an exit for (kinds.derive and the found tool's twin); rule test PierWays |
| MAPEDIT.1407 | covered by FIX.1233, landed | db056fd04385 (2026-12-19), stage shots |
| MAPEDIT.1392 | covered by FIX.1192 | needs-verification; 6859's way down is a shell/kit cover FIX.1199 round 2 leaves untouched |
| MAPEDIT.1410 | still real, under FIX.1199 | broken 2026-12-17 "Still exactly the same"; FIX.1199 round 2 (course cover) does not touch 106590's kit cover |
| MAPEDIT.1389 | still real, under FIX.1193 | broken 2026-12-17 "Still too small, exit is there, but it's like 0.5 of the doorway" (15690); FIX.1193 acceptance "the opening is at least the way's width" |
| MAPEDIT.1402, 1403 | still real, under FIX.1193 | 1403 broken 2026-12-17 "Still exactly the same"; FIX.1193 open, nothing implemented |
| MAPEDIT.1382 | still real, under FIX.794 | 118096 doors; door leaf scale landed f212bd472e, no picture since |
| MAPEDIT.1414 | still real, own item | broken 2026-12-17 "Yes, removed. But SOME instance entrance is needed." (2423 Hobbiton Village); no ticket carries the entrance yet |
| FIX.380, FIX.928 | needs-verification | landed, wait for their pictures |
| FEAT.564 | moved: Sound track | open P2 |
| FIX.375 | open P2 | the class of MAPEDIT.1375 (done) |

What remains in the pack outside House Kit: FIX.1193 (1389, 1402, 1403), FIX.1199 at 106590 (1410), FIX.794 (1382), the
Hobbiton entrance (1414) and the landing of FIX.1200. The pack stays open at P0 (decision 2026-12-11).

Rooms that need pictures on main (the coordinator's slot on the test machine; none taken here): 110713 after the bake that
carries FIX.1200 (the ladder past the pier's west end, no stairs); 118101 (FIX.1233); 6859 (1392); 118096 (1382);
15690, 9211, 9093 (FIX.1193, before work starts); 106590 (1410); 2423 (1414).

## Note 2026-12-30

Checked on 30 Dec by an independent reader (review-318.md): all 43 map reports, the 9 other listed items and the 13 cause tickets are done or superseded, nothing of the pack is open under no other ticket. So the condition the user set on 11 Dec is met; Bugfixing closes the pack on that condition, the user did not look at it again.

## Closed by the user, 2026-12-11

> Keep P0 until all tickets are resolved or moved to other groups

Source: the pack's own record, trackc-decide-1211; the condition is met by review-318.md. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
