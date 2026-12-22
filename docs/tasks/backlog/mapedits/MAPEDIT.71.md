---
id: "MAPEDIT.71"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.71"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.71 — Rivendell yard: the River House, the legend home, the House of Healing and the Small Wooden Building instances; 8037's stretch

## Request

Request: the user, 2026-10-18, verbatim:
- D (the River House): "All west south etc from 95771 -> instance, instance squashed into 7990. 7990 itself moved 1s of 8013"
- D2 (the legend home): "97059 and rooms n and s -> instance (legend home)"
- E/F (by the Warrior Training Yard 96845): "96867 instance, 96846 and d w also instance"
- 8037: "Make 8037 normal size", then "Ok, not normal size. Accomodate the easter stretch."
Rooms / stable keys: inside Rivendell (patch:mume:10085070, storey -2 of its frame): 7990, 95771, 95772, 114402 (house:mume:11570877); 8013, 7989; 97059, 97061, 97060 (house:mume:72436), 8044; 96867, 96845; 96846, 96837, 96849 (house:mume:1647928); 8037, 8007.
Expected result: as the words; only these rooms; not the MAPEDIT.33 rework.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch: mapedit8 (height/mapedit8). Frame: Rivendell's instance frame (patch:mume:10085070). Specs: tools/place_by_hand/mapedit8_extras.json
(D, D2, E) and tools/place_by_hand/rivendell.json's own entry for house:mume:1647928 (F; that spec owns it), written to spaces.json.

| item | before | after | exits after |
|---|---|---|---|
| D 7990 The River House | in the house miniature at (398.33,-29.75), 1/3 x 1/2 | (397,-30) a whole cell, one south of 8013 and one north of the pier 7989 | north 8013 meets; south 7989 meets; west into the instance |
| D 95771, 95772, 114402 | house:mume:11570877, a miniature at (397..398,-30) entered from the pier | an instance (portal, door icon) entered by 7990's west way, its footprint a 7x7 spot inside 7990's west edge ("squashed into 7990"); 7990 removed from the house | inside unchanged (95771 south 95772, west 114402 meet) |
| D2 97059, 97061, 97060 | house:mume:72436, a miniature 3 cells tall east of 8044 | an instance (portal, house icon: a modest house's door) from 8044's east [door], a 7x7 spot inside 8044's east edge | inside: 97059 north 97061, south 97060 meet |
| E 96867 Rilmamir's House of Healing | a room of the frame at (393,-26) | an instance of its own (house:hand:house-of-healing, door icon) from 96845's east [door], inside 96845's east edge | -- |
| F 96846, 96837, 96849 | house:mume:1647928, a miniature north of 96845 | an instance (house icon: a small wooden building) from 96845's north way, inside its north edge | 96846 down 96837, 96837 west 96849 meet |

"d w" read against the map: d = 96846's down to the Dark Cellar 96837, w = the cellar's west way to the Storage Room 96849: the house's
three rooms, exactly the rule's house.
8037: the stretch as MAPEDIT.33 has it, (391.5..394.5,-28), touches nothing on its east part: it meets The Courtyard 8007 east, 96836
north and 8040 south; (393,-27) and (394,-27) are the stables 8042 and the herbalist 8039 and (394,-29) the jeweller 8038, none of
them overlapping or leading into it. The problems the map shows are on its other ways: west to Trail through a Pine Forest 8036 at
(387,-28) is a jump over four cells (389..391 empty; 388 was Nain's Chamber, now in the legend home's instance), and up to 8050 is
not over it. Not changed: neither is the east stretch, and making it meet 8036 would stretch it to 7 cells or move 8036. Open
question for the user: "the easter stretch" = keep it as it is (done), or stretch 8037 further, and which way?
Undo: drop the entries from mapedit8_extras.json and reapply; restore rivendell.json's house:mume:1647928 to its footprint only and reapply.

### Legend homes (the user, 2026-10-18, verbatim)

"115011 - instance. Lets actually separate instances and make a special case for legendhome. For legendhomes there will be just a door,
no other representation for the actual instance. Just a door in that direction where the instance is and thats it"; "All instances I
called out in rivendell in this session are instances"; "Actually, add a whole new room or instance type if you can - legendhome";
"Legendhomes may be completelly disregarded and are literally just doors in the wall with instasnce behind. No impact on geometry";
the rule: "17892 and 2 west legendhome. I actually always give the entrance room as legendhome. If there are rooms deeper, they are
legendhome. Sometimes as in greys case there may be a oneway out"; and the homes named: "97460 legendhome"; "115387 legenhome, 99000
legendhome"; "95144 legendhome", "8022 legendhome", "119836 legendhome"; "119443 legend home, This and eastern room"; "95149 and 96867
legendhomes"; "103420 legendhome", "103423 legendhome"; "97059 1n and 1s legendhome."; "this whole line from 101336 to 101335 is
legendhomes resedewncy area all exits w n s etc there are legendhomes"; "and this one too 105144".

Made by tools/place_by_hand/mapedit8_legend_homes.py (the rule as code: the named first room and every room reached from it without
going back through the room leading in or into a room of the world: a room with an area, the residency street 101336..101335, the
Entrance Hall 97059, the Vineyards 8020) into tools/place_by_hand/mapedit8_legend_homes.json: one space legend:hand:<first room> a
home, `display: "legendhome"` (its own kind: no cell, no footprint, a door on the entering side), and the rules' spaces that held them
rejected (house:mume:11570877, 72436, 1647928, 1457434, 14818248, 437789, cave:mume:437789, cave:mume:8229673, house:mume:1799422);
house:mume:15866573 (town_icons.json) keeps 8015 and gives up 17892-17894. The homes (with 103417, and the long list of 2026-10-18: "109998 legendhome 110065 legendhome 115659 legendhome 95142, 18151, 18150, 119852, 119837, 97482, 95139 97483, 98947, 97484 and rooms behind all legendhome 17943, 97487 and all rooms behind legendhomes 97481, 97480 legendhomes 8074 legendhome 8072 and eastr i think also legendhome"; 8072 A Hallway reads as a private house ("Separated by an oakdoor from the rest of Rivendell, this strange house"), so 8072, the White Hall 8071 east of it and Olorion's Bedroom 8074 (named too) are one home, its door on 8073 Private Cubicle's east side; the user's cap "like 2-3 usually, no more": every home is 1-3 rooms but Jaak's Treehouse 119846, whose 5 rooms behind 101336's way up are four legends' rooms (Jaak, Aurora, Ayl, Tie): kept as one home, for the user to check, "103417 legendhome"); house:map:103423, the house the rules found inside the Watery Path's home, rejected too; 97059 kept at (388,-27) by a hand line (its house rejected):


Later lists (2026-10-18, verbatim): "110125, 110126 legendhome / 105083 legendhome / 105142, 105143, 119838 119839 legendhome"; "110124
104157 legendhoimes"; "116487 legendhome"; "113474, legendhoime"; "111186 all rooms to the east legendhomes" (read: 111186 and the ledge
walk east of it, 111187, 111188, 111189, are ordinary rooms; the rooms off it are homes, as on the 101336 street); "All up from 113466
and all up 113456 are trail and all doors are legendhomes, can mark the whole branch as such" (read: every room up the two trees reached
without a door is the trail, 18 rooms with the two feet; every door off it a home's first room). Named rooms in one home made one home
(110125+110126, 119838+119839). Also rejected/trimmed: house:mume:9024135 (town_icons.json, Columbia's Condo), the runtime stacks
stack:103418, stack:111189, stack:119840; patch:mume:14392795 (the Bruinen patch) gives up 114374, 114375, 113411. 86 homes in all:

| first | name | rooms | door (room side) | way out |
|---|---|---|---|---|
| 95771 | A Short Hall | 95771 95772 114402 | 7990 west | - |
| 97061 | Dwarven Council | 97061 | 97059 north | - |
| 97060 | Nain's Chamber | 97060 | 97059 south | - |
| 96867 | Rilmamir's House of Healing | 96867 | 96845 east | - |
| 96846 | A Small Wooden Building | 96846 96837 96849 | 96845 north | - |
| 115011 | Grand Entryway | 115011 115012 115013 | 114395 east | - |
| 97460 | Telessar's Lounge | 97460 | 114395 north | - |
| 115387 | Jaagern's Foundry | 115387 | 8045 south | - |
| 99000 | Earile's Garden of Meditation | 99000 | 8045 north | - |
| 95144 | Living Room | 95144 95145 | 8020 north | - |
| 8022 | Galawon's Living Room | 8022 17951 17952 | 8021 north | - |
| 119836 | Risneth's Chamber | 119836 | 8021 east | - |
| 119443 | A Terrace | 119443 119444 | 114395 up | 119443 west to 8014 |
| 17892 | Stairwell | 17892 17893 17894 | 8015 down | - |
| 95149 | Carlton's Suite | 95149 | 96845 west | - |
| 103420 | Large Smooth Cavern | 103420 103421 103422 | 8030 east | - |
| 103423 | Watery Path among the Trees | 103423 103424 103425 | 8030 south | - |
| 105144 | Gail's Hideout among the Swaying Branches | 105144 | 101334 up | - |
| 103417 | The Vestibule | 103417 103418 103419 | 8034 south | - |
| 109998 | Oropher's Study | 109998 | 105212 north | - |
| 110065 | Sarion's Study | 110065 110066 | 105212 west | - |
| 115659 | Rova's Legendarium | 115659 | 104123 north | - |
| 95142 | Alderik's Chamber | 95142 | 104123 east | - |
| 18151 | Mithrel's Patio | 18151 | 18141 north | - |
| 18150 | Domy's Living Quarters | 18150 | 18142 north | - |
| 119852 | Tatanka's Chamber | 119852 | 18143 north | - |
| 119837 | Kaka's Royal Bedchamber | 119837 | 18144 north | - |
| 97482 | Hall of the Sunrise | 97482 | 18146 west | - |
| 95139 | Galadon's Sanctum | 95139 | 8053 north | - |
| 97483 | Orodreth's Private Bedroom | 97483 | 8053 south | - |
| 98947 | Entrance | 98947 98948 98949 | 8048 up | - |
| 97484 | A Simple Livingroom | 97484 97485 97486 | 8048 south | - |
| 17943 | Narrow Corridor | 17943 17944 17945 | 8047 up | - |
| 97487 | Dome-shaped Passage | 97487 97488 97489 | 8047 south | - |
| 97481 | Ankor's Bower | 97481 | 8056 north | - |
| 97480 | Aiddar's Bedchamber | 97480 | 8056 west | - |
| 8072 | A Hallway | 8072 8071 8074 | 8073 east | - |
| 110125 | Asclepius' Refuge | 110125 110126 | 105081 up | - |
| 105083 | Mbahdukun's House | 105083 | 105081 north | - |
| 105142 | The Midnight Sanctum | 105142 | 104154 north | - |
| 105143 | Kaldae's Room of Prayer | 105143 | 104154 east | - |
| 119838 | Columbia's Condo | 119838 119839 | 104155 west | - |
| 110124 | Shambler's Hideout behind the Vines | 110124 | 104156 north | - |
| 104157 | A Blue Room | 104157 | 104156 east | - |
| 116487 | Chezkla's Conservatory | 116487 | 113458 up | - |
| 113474 | Thelomando's Study | 113474 | 111185 north | - |
| 113475 | Muezza's Sanctuary | 113475 | 111187 north | - |
| 113477 | Taramikir's Condo | 113477 119853 | 111188 north | - |
| 113476 | Djoko's Chamber | 113476 | 111188 east | - |
| 114374 | Mangkubumi's Garden | 114374 114375 | 111189 west | - |
| 113411 | Budach's Treehouse | 113411 | 111189 up | - |
| 116577 | Missy's Hideout | 116577 | 113489 west | - |
| 116490 | Small Study | 116490 | 113479 north | - |
| 119745 | Raudo's Alcove | 119745 | 113483 south | - |
| 116489 | Eristor's Humble Abode | 116489 | 113483 west | - |
| 116491 | Derek's Alcove | 116491 | 113481 north | - |
| 114377 | Sudo's Homestead among Roots and Vines | 114377 | 113481 east | - |
| 113525 | Valacel's Room of Respite | 113525 | 113497 north | - |
| 116488 | Dimly-Lit Lounge | 116488 | 113482 east | - |
| 119842 | Sanson's Tree House | 119842 119843 | 113501 south | - |
| 115200 | Naysheela's Parlour | 115200 | 113499 north | - |
| 116467 | Alariel's Loft | 116467 | 113499 east | - |
| 119743 | Parmitu's Skylight Lounge | 119743 | 113498 north | - |
| 120181 | Akasha's Meditation Chamber | 120181 120208 | 113498 south | - |
| 116465 | Bezos's Prime Home | 116465 | 113498 east | - |
| 120180 | Dimly-Lit Chapel | 120180 | 113498 west | - |
| 119744 | Alligator's Sunbath | 119744 | 113500 south | - |
| 119840 | Mirasantika's Chamber | 119840 119841 | 113500 east | - |
| 103028 | Silglin's Laboratory | 103028 | 101336 north | - |
| 103307 | Tanmh's Study of Solitude | 103307 | 101336 south | - |
| 103306 | Fantasy's Xanadu | 103306 | 101336 west | - |
| 119846 | Jaak's Treehouse among the Living Vines | 119846 119850 119847 119848 119849 | 101336 up | - LARGE (5 rooms: check) |
| 103023 | Kazadoe's Praying Room | 103023 | 101329 north | - |
| 103024 | Mendez' Hall of Healing | 103024 | 101330 north | - |
| 115658 | Tindomiel's Garden of Twilight | 115658 | 101330 south | - |
| 103025 | A Pavilion | 103025 | 101331 north | - |
| 103761 | Wabbly's Wizard Keep | 103761 | 101331 south | - |
| 103026 | Maverick's Sanctuary | 103026 | 101332 north | - |
| 103760 | Naron's Mansion | 103760 | 101332 south | - |
| 103759 | Sjivi's Royal Bedchamber | 103759 | 101333 north | - |
| 104098 | Corvax' Foggy House | 104098 | 101333 south | - |
| 103162 | Angie's Dwelling Place | 103162 | 101334 north | - |
| 104097 | Gelmir's Meditation Chamber | 104097 | 101334 south | - |
| 103027 | A White Chamber | 103027 | 101335 north | - |
| 104099 | Crazy Wizard's Hut | 104099 | 101335 south | - |
| 104096 | A Small House | 104096 | 101335 east | - |

Against the earlier readings: 119443 "This and eastern room" = the rule's 119443 + 119444, with the Terrace's west way to 8014 the
one-way out ("greys case": Gray's Dwelling 119444); 96846 "d w" = the rule's 96846, 96837, 96849; 95771 and 115011 the same rooms.
Different: D2 (the earlier reading took 97059, 97061, 97060 as one): now "97059 1n and 1s": 97061 and 97060 two homes, 97059 a room of
Rivendell with their doors north and south. The street: 8 rooms (101336, 101329-101335), 18 homes off it (the table's rows from 103028
on, and 105144 named too); 101329 south (8044) and 101335 down (8020) lead into Rivendell's rooms, not homes. The street keeps its cells
(it stood in a row already; nothing to close up).
114395/114396: "one to the 1n" read as 114396 moved one north into 114395's cell, 114395 the north half (398,-27.75) and 114396 the
south half (398,-28.25) of (398,-28) in Rivendell's frame; (398,-29) freed (7990 stands at (397,-30), no clash). Its up to the Terrace
is now a legend home's door.

### 8045 beside 8013; the Terrace (the user, 2026-10-18, verbatim)

"8045 and 8013 should stand right next to each other. Legendhomes may be completelly disregarded and are literally just doors in the
wall with instasnce behind. No impact on geometry"; "119443 legend home, This and eastern room".
- The legend homes stand in their own instance frames: no cell of Rivendell's frame (their 7x7 hand footprints lie inside the entering
  room and reserve nothing; the legend_home kind draws none of it).
- 8045 Path to the Fields: before (402,-29) 1x1, its west way to 8013 (397,-29) a jump over four cells; after (400,-29) 5x1, covering
  397.5..402.5: west meets 8013, east meets the Fields 8034 as before; north (99000) and south (115387) its legend-home doors. Smallest
  change: shifting the fields' block (8034, 8033, 8020, 8021, 8029, the halls, 99001-99002-103763 ...) four cells west instead would put
  The Entrance Hall 99001 into Guards' Office 114395's cell; no other room moves.
- house:hand:the-terrace: A Terrace 119443 and Gray's Dwelling 119444 (east of it; nothing else behind), a legend home entered by
  114395's way up (a door at the stair); its cells (399..400,-30) freed.

## Result and handoff

Focused checks / found refresh / bake: the mapedit8 batch report. Visual acceptance: not inspected. Status: needs-verification.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.

**2026-10-25 (MAPEDIT.109, branch mapedit/fornost-legendhomes):** the user, verbatim, of the legend homes: "Actually What I
wanted to say about legendhomes - just doors looks dull, when there IS place for the houses. Like on the screenshot. Just one
"house" icon would be fully enough. It may still be an instance. Also the same applies to rivendell." A display rule for every
legend home (LayoutPlacement.legend_house()): one small house stands in the free cell across the side it is entered by, else
the door alone. Rivendell's: 31 of its frame's 50 homes now stand as a house (the residency street's row -24 and the rows by
the yard), 19 stay doors where the cell is taken; no layer change here (MAPEDIT.109 has the captures).
