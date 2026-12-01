# Houses: the rollout's dry run (FEAT.271)

Written by `python3 tools/house_waves.py` from the baked world. Nothing here is applied: the scope is still the pilot.

| Wave | Buildings | Proposed | Refused |
|---|---:|---:|---:|
| 0 pilot | 6 | 0 | 0 |
| 1 whole cell | 123 | 76 | 7 |
| 2 in its room | 114 | 0 | 3 |
| 3 instance, no model | 78 | 15 | 49 |
| has its model | 19 | 0 | 0 |

## Refused, and why

| Rooms | Name | Wave | Why |
|---|---|---:|---|
| 778 779 | Roadside Alehouse | 3 | a hand line already holds this place (space:roadside-alehouse): a hand's work is not overwritten |
| 2163 | Ranger Outpost | 3 | a hand line already holds this place (space:ranger-outpost): a hand's work is not overwritten |
| 2261 2262 | Inside a Small Hobbit Hole | 3 | a hand line already holds this place (space:inside-a-small-hobbit-hole): a hand's work is not overwritten |
| 2905 2906 2907 2908 | Deserted Smial | 3 | a hand line already holds this place (space:deserted-smial): a hand's work is not overwritten |
| 3141 3142 3143 3144 | Maggot's Farm | 3 | its rooms are part of a larger place: space:maggot-s-farm |
| 4336 4337 4338 4339 | Hidden Islet | 3 | no dry compass way in from outside (its ways: down, east, up, west) |
| 5770 5771 5772 5773 | Path to the Inn | 3 | a hand line already holds this place (space:the-inn-at-the-last-bridge): a hand's work is not overwritten |
| 8343 | Animal Pen | 2 | a hand placed its room 8343 (a map edit's position or size): a space would drop that line |
| 8558 | An Old Mountain Hut | 3 | a hand line already holds this place (space:an-old-mountain-hut): a hand's work is not overwritten |
| 9176 9177 9178 9179 | A Flooded Escape Tunnel | 3 | a hand line already holds this place (space:a-flooded-escape-tunnel): a hand's work is not overwritten |
| 9547 | Humble Home | 3 | a hand line already holds this place (space:humble-home): a hand's work is not overwritten |
| 9576 | Bee-keeper's Abode | 3 | a hand placed its room 9576 (a map edit's position or size): a space would drop that line |
| 9577 9579 | Trapper's Lodge | 3 | a hand line already holds this place (space:trapper-s-lodge): a hand's work is not overwritten |
| 10344 109439 | Inside a House | 3 | a hand line already holds this place (space:inside-a-house): a hand's work is not overwritten |
| 11792 11793 | A Fine Lawn | 3 | a hand line already holds this place (space:mume:2256101): a hand's work is not overwritten |
| 12334 12335 12336 12337 | In a Hidden Village | 3 | a hand placed its room 12339 (a map edit's position or size): a space would drop that line |
| 17171 | On a Flet | 2 | its rooms are part of a larger place: space:path-in-the-mallorn-forest |
| 17483 | (no name) | 1 | no dry compass way in from outside (its ways: none) |
| 17692 929 982 | Abandoned Farmhouse | 3 | a hand placed its room 982 (a map edit's position or size): a space would drop that line |
| 18071 18072 18073 | A Small Garden | 3 | an exception (house_exceptions.json): a legend home on a town's street: stays as it is |
| 18806 18807 18808 18809 | North Tower | 3 | a hand line already holds this place (space:a-space-in-rohan-1): a hand's work is not overwritten |
| 95760 95761 95762 99350 | Under the Causeway | 1 | a hand placed its room 95760 (a map edit's position or size): a space would drop that line |
| 98196 98197 98198 98199 | Threshold to a Shelter | 3 | a hand line already holds this place (space:threshold-to-a-shelter): a hand's work is not overwritten |
| 98356 | Up in the Outlook Post | 1 | no dry compass way in from outside (its ways: down) |
| 101802 101803 | An Animal Paddock | 3 | a hand line already holds this place (space:an-animal-paddock): a hand's work is not overwritten |
| 103778 103779 | A Dark Forest Chapel | 3 | a hand line already holds this place (space:a-dark-forest-chapel): a hand's work is not overwritten |
| 104579 104580 104625 104626 | Farmyard | 3 | a hand placed its room 104579 (a map edit's position or size): a space would drop that line |
| 104742 104743 | Well-kept Barn | 3 | a hand line already holds this place (space:well-kept-barn): a hand's work is not overwritten |
| 105039 13463 | Old Pantry | 3 | an exception (house_exceptions.json): a legend home entered from the water: no ground for a house |
| 109137 | The Outer Threads of the Spider Web | 1 | a hand placed its room 109137 (a map edit's position or size): a space would drop that line |
| 109138 | The Outer Threads of the Spider Web | 1 | a hand placed its room 109138 (a map edit's position or size): a space would drop that line |
| 109193 | The Outer Threads of the Spider Web | 1 | a hand placed its room 109193 (a map edit's position or size): a space would drop that line |
| 109566 109567 109568 | An Abandoned Mountain Cabin | 3 | a hand placed its room 109566 (a map edit's position or size): a space would drop that line |
| 110531 | Sheepfold | 2 | a hand placed its room 110531 (a map edit's position or size): a space would drop that line |
| 110814 110815 110816 110817 | Rundown Entryway | 3 | no seat within the fill limit: least move 5.19 (fill 5.19, cut 1.00) |
| 112549 13762 13763 13764 | Dunlending Cottage | 3 | a hand line already holds this place (space:a-space-in-dunland-1): a hand's work is not overwritten |
| 113542 113791 114531 114532 | Guard's Quarters | 3 | a hand line already holds this place (space:elostirion): a hand's work is not overwritten |
| 113720 113721 113722 | Way Station of Tower Hills | 3 | a hand line already holds this place (space:way-station-of-tower-hills): a hand's work is not overwritten |
| 114101 114102 114103 114104 | Hidden Orkish Outpost | 3 | a hand line already holds this place (space:hidden-orkish-outpost): a hand's work is not overwritten |
| 114940 | Josie's Smial | 3 | an exception (house_exceptions.json): a legend home on a town's street: stays as it is |
| 116452 12811 12812 12813 | Underground Stream | 3 | a hand line already holds this place (space:secluded-village): a hand's work is not overwritten |
| 116627 1582 1583 1584 | Elven Village | 3 | an exception (house_exceptions.json): Elven Village, a legend home of 30 rooms: no owned model (building:temple-elven requested, docs/model-requests.md) |
| 116673 116674 117448 117449 | Entrance Hall of a Small Tower | 3 | a hand line already holds this place (space:entrance-hall-of-a-small-tower): a hand's work is not overwritten |
| 116935 116938 116939 116940 | Dark Entryway | 3 | a hand line already holds this place (space:dark-entryway): a hand's work is not overwritten |
| 117249 117250 117251 | Ground Floor of a Tower | 3 | a hand line already holds this place (space:ground-floor-of-a-tower): a hand's work is not overwritten |
| 117467 117468 117469 117470 | Barnyard | 3 | a hand placed its room 117472 (a map edit's position or size): a space would drop that line |
| 117524 117525 | Old Druid's House | 3 | a hand line already holds this place (space:old-druid-s-house): a hand's work is not overwritten |
| 118124 118125 | Cosy Smial | 3 | its rooms are part of a larger place: space:dirt-road |
| 118614 118615 | Decrepit Stable | 3 | a hand line already holds this place (space:decrepit-stable): a hand's work is not overwritten |
| 119163 | Guardroom | 3 | a hand line already holds this place (space:the-guardroom-by-the-covered-bridge): a hand's work is not overwritten |
| 119747 119748 119749 | Earthen Cottage | 3 | an exception (house_exceptions.json): a legend home on a town's street: stays as it is |
| 119775 119778 119779 119780 | Black Stone Corridor | 3 | its rooms are part of a larger place: space:dense-forest-near-a-tower |
| 120220 | (no name) | 1 | no dry compass way in from outside (its ways: down, south, unknown) |
| 120629 120630 120631 120632 | Trail to a Farm | 3 | a hand line already holds this place (space:trail-to-a-farm-2): a hand's work is not overwritten |
| 19814 19815 19816 | A Dim Hallway | 3 | an exception (house_exceptions.json): legend home in rock under a hill: its words name no house |
| 101425 101426 101427 | Cavern Entrance | 3 | an exception (house_exceptions.json): legend home, a cavern: its words name no house |
| 17720 18069 18070 | The Pine Grove | 3 | an exception (house_exceptions.json): legend home, a pine grove: its words name no house |
| 19817 19818 19819 | The Treehouse Hallway | 3 | an exception (house_exceptions.json): legend home inside a great tree: its words name no house |
| 19820 19821 19822 | Underneath a Hatch | 3 | an exception (house_exceptions.json): legend home under a hill's hatch: its words name no house |

## Drawn where they stand (the model over the room, no kit wall, nothing moved)

| Rooms | Name | Model | Why not a separate place |
|---|---|---|---|
| 707 | A Hunting Cabin | Small_Cabin | it stands by a town: its place in the town's layout stays |
| 744 | Above a Mine Entrance | Timbered_House | a hand placed its room 744 (a map edit's position or size): a space would drop that line; the land under it is not level (3.12 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 760 | The Stables | Small_Shed | a hand placed its room 760 (a map edit's position or size): a space would drop that line |
| 776 | Oak Cabin | Small_Cabin | a hand placed its room 776 (a map edit's position or size): a space would drop that line |
| 1020 | Old Ruins | Ruined_Stone_Cottage | a hand placed its room 1020 (a map edit's position or size): a space would drop that line |
| 2664 | The Floating Log | Hobbit_Thatched_Cottage | it stands by a town: its place in the town's layout stays; the land under it is not level (1.94 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 3138 3139 3140 | Kitchen | Hobbit_Thatched_Cottage | it stands by a town: its place in the town's layout stays |
| 3956 | In an Overgrown House | Ruined_Cabin | its rooms are part of a larger place: space:a-space-in-fornost-1 |
| 3974 | Inside the Old House | Ruined_Stone_Cottage | its rooms are part of a larger place: space:a-space-in-fornost-1 |
| 4765 18046 18047 | Left Wing of a Dunadan Mansion | Timbered_House | a hand line already holds this place (space:left-wing-of-a-dunadan-mansion): a hand's work is not overwritten; the land under it is not level (3.40 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 5280 | A Burial Crypt | Dark_Chapel | the layout draws its room 5280 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 5704 | The Entrance Hall of the Temple | Temple_Ancient_Stone | a hand line already holds this place (space:the-entrance-hall-of-the-temple): a hand's work is not overwritten; the land under it is not level (0.84 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 5994 5995 17767 17768 | In an Old Kitchen | Numenorean_Tower_Ruined_Shell | its rooms are part of a larger place: space:a-dirty-livingroom; the land under it is not level (0.64 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 6164 6165 6166 6167 | A Musty Old Room | Tudor_Cottage | a hand line already holds this place (space:a-musty-old-room): a hand's work is not overwritten |
| 6561 6562 6563 | Fortress | Numenorean_Tower_Ruined_Shell | the layout draws its room 6561 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (1.20 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 7298 | The Hunter's Lodge | Small_Cabin | the layout draws its room 7298 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (7.62 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 7574 | Inside the Gate | Tower_Small_Mannish | a hand placed its room 7574 (a map edit's position or size): a space would drop that line; the land under it is not level (0.76 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 7576 | Town Hall | Village_Timber | a hand placed its room 7576 (a map edit's position or size): a space would drop that line |
| 7578 | Hillmen House | Timbered_House | a hand placed its room 7578 (a map edit's position or size): a space would drop that line |
| 7730 | Small Hut | Small_Cabin | a hand placed its room 7730 (a map edit's position or size): a space would drop that line; the land under it is not level (4.29 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 7801 | Broken-down Guardshack | Ruined_Stone_Cottage | its rooms are part of a larger place: space:alley |
| 7810 | In the Kiln | Village_Timber | its rooms are part of a larger place: space:alley |
| 9174 9175 | Flimsy Hut | Ruined_Cabin | the layout draws its room 9174 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 9188 | Ruined Cottage | Ruined_Stone_Cottage | a hand placed its room 9188 (a map edit's position or size): a space would drop that line |
| 9211 9212 | Inside the Belly of an Old Tree | Single_Tree_Hollow_Old | the layout draws its room 9211 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.99 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 9757 9758 9759 | An Untidy Kitchen | Small_Shed | the layout draws its room 9757 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 10357 | Home of a Woodman | Village_Timber | the layout draws its room 10357 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 11311 | General Store | Treehouse | its doorstep 11312 stands in a place drawn apart: it has no floor on the land |
| 11315 | Large Lovely Home | Treehouse | its doorstep 11312 stands in a place drawn apart: it has no floor on the land |
| 11317 | Home within the Trees | Treehouse | its doorstep 11316 stands in a place drawn apart: it has no floor on the land |
| 11318 | Baker's Home | Treehouse | its doorstep 11319 stands in a place drawn apart: it has no floor on the land |
| 11326 | House in the Trees | Treehouse | its doorstep 11325 stands in a place drawn apart: it has no floor on the land |
| 11905 | Small Wooden Shack | Small_Cabin | no dry compass way in from outside (its ways: east, north, south, west) |
| 12079 12080 | In the Small Cottage | House_Ruined | a hand line already holds this place (space:in-the-small-cottage): a hand's work is not overwritten |
| 12590 12591 | Decaying Building | Ruined_Stone_Cottage | the layout draws its room 12590 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.97 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 12879 | In a Small Hut | Small_Cabin | the layout draws its room 12879 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 13226 | A Decaying Hut | Ruined_Cabin | the layout draws its room 13226 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 13787 | A Large Tent | Large_Tent | its rooms are part of a larger place: space:a-space-in-dunland-3 |
| 13982 | Inside a Farm House | Dunland_Round | the layout draws its room 13982 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 14140 | Storage Lodge | Small_Cabin | its rooms are part of a larger place: space:a-space-in-dunland-2 |
| 14141 | Dunlender Home | Timbered_House | its rooms are part of a larger place: space:a-space-in-dunland-2 |
| 14409 14410 | The Remains of an Inn | House_Ruined | the layout draws its room 14409 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 14419 | The Metalworks | Timbered_House | its rooms are part of a larger place: space:between-the-gates |
| 14420 | Stables | Small_Shed | its rooms are part of a larger place: space:between-the-gates |
| 14422 | Rough Barracks | Large_Tent | its rooms are part of a larger place: space:between-the-gates |
| 14426 | Tailor's Shop | Timbered_House | its rooms are part of a larger place: space:between-the-gates |
| 14431 | The Toad and Whistle Inn | Dunland_Round | its rooms are part of a larger place: space:between-the-gates |
| 14432 | Grocer's Tent | Large_Tent | its rooms are part of a larger place: space:between-the-gates |
| 14433 | Small Pub | Timbered_House | its rooms are part of a larger place: space:between-the-gates |
| 15690 96013 | Hidden Camp | Village_Timber | the layout draws its room 15690 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 15929 | An Old Barn | House_Ruined | the layout draws its room 15929 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 17199 | Inside a Hut | Small_Cabin | the layout draws its room 17199 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (1.64 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 17202 | Hunter's Cot | Village_Timber | the layout draws its room 17202 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 17271 | Small Hut | Small_Cabin | the layout draws its room 17271 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.68 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 17283 | Freuf's Bakery | Village_Timber | its rooms are part of a larger place: space:trail-to-a-farm |
| 17285 | The Chief's Cabin | Small_Cabin | its rooms are part of a larger place: space:trail-to-a-farm |
| 17287 | A Thatched-roofed House | Timbered_House | its rooms are part of a larger place: space:trail-to-a-farm |
| 17289 | A Storing Hut | Small_Cabin | its rooms are part of a larger place: space:trail-to-a-farm |
| 17292 | Inside the Anduin Lighthouse Tavern | House_Ruined | the layout draws its room 17292 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 17695 | Barn | Barn | the layout draws its room 17695 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 17708 | The Golden Perch | Hobbit_Low_Thatch | it stands by a town: its place in the town's layout stays |
| 18534 18547 18548 | Guardpost along the Wall | Tower_Small_Mannish | the layout draws its room 18534 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 18761 18762 | Decaying Barn | House_Ruined | its rooms are part of a larger place: space:overgrown-farmyard |
| 18794 | Large Tent | Large_Tent | the layout draws its room 18794 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 18795 | Large Tent | Large_Tent | the layout draws its room 18795 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 18863 | A Small Stall | Village_Timber | the layout draws its room 18863 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 21365 | An Abandoned Ent-home | Tree_Trunk_Giant_Chamber | the layout draws its room 21365 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 21932 | Thatched Workshop | Elven_Cottage | the layout draws its room 21932 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.78 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 78443 78444 78445 78448 | Kitchen | Village_Timber | the layout draws its room 78443 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 93651 | Inside a Small Stone Building | Ruined_Stone_Cottage | a hand placed its room 93651 (a map edit's position or size): a space would drop that line |
| 96168 96169 96170 96171 | Inside the Watchtower | Tower_Small_Mannish | the layout draws its room 96168 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 97154 | Inside a Fallen Tree | Fallen_Trunk_C | the layout draws its room 97154 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 97493 | Outpost | Tower_Small_Mannish | the layout draws its room 97493 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 97574 | Inside a Cabin | Small_Cabin | the layout draws its room 97574 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 98464 | Inside the Musty Lodge | Small_Cabin | the layout draws its room 98464 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 98745 | A Small Hut in the Plains | Small_Cabin | the layout draws its room 98745 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 98810 | Rich Tent | Large_Tent | the layout draws its room 98810 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (1.24 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 98919 | Abandoned Barn | Barn | the layout draws its room 98919 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 101638 101639 | A Ruined Building | Ruined_Stone_Cottage | the layout draws its room 101638 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 101674 101675 101676 | Entering a Damp Chamber | Tower_Small_Mannish | the layout draws its room 101674 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.85 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 103125 | Dugout Room in the Brambles | Hobbit_Overgrown | its rooms and its doorstep 103124 are one place the rules found (space:bramble-tunnel): a space would take the doorstep off the land |
| 104072 | Ruined Barracks | Ruined_Cabin | its rooms are part of a larger place: space:ruins-of-a-house |
| 104543 | Inside a Cottage | Ruined_Stone_Cottage | the layout draws its room 104543 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 104736 | Lumberjack's Hut | Small_Cabin | the layout draws its room 104736 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 104817 | Herder's Lodge | Small_Cabin | the layout draws its room 104817 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 105509 | Remnants of a Pen | Ruined_Stone_Cottage | its rooms are part of a larger place: space:an-overgrown-courtyard |
| 105510 105511 | Blackened Walls | Ruined_Stone_Cottage | its rooms are part of a larger place: space:an-overgrown-courtyard |
| 105513 | An Abandoned Hut | Ruined_Cabin | the layout draws its room 105513 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 106417 | A Deteriorating Farmhouse | House_Ruined | the layout draws its room 106417 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 107263 107264 | Inside an Oak | Tree_Trunk_Giant_Chamber | a hand placed its room 107264 (a map edit's position or size): a space would drop that line |
| 107545 107546 107566 | Sleeping Quarters | Ruined_Cabin | the layout draws its room 107545 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110034 | Within an Old Oak | Tree_Trunk_Giant_Chamber | the layout stands its room 110034 on storey 1 at 66,-76, not at its map cell: as a space's room it would come down onto the land; the land under it is not level (10.74 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 110305 | Small Cottage | Cosy_Hut | the layout draws its room 110305 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (2.77 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 110453 | Airy House | Village_Timber | the layout draws its room 110453 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110456 | Barn | Large_Barn | the layout draws its room 110456 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (1.12 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 110488 | Wooden Shelter | Tree_Trunk_Giant_Chamber | the layout draws its room 110488 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110503 | Inside a Hunter's Hut | Small_Cabin | the layout draws its room 110503 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110528 | Shepherd's Home | Village_Timber | the layout draws its room 110528 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110540 | Whitewashed Kitchen | Village_Timber | its rooms are part of a larger place: space:whitewashed-kitchen; the land under it is not level (2.34 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 110566 | The Wavecrest Tavern | Elven_House | its rooms are part of a larger place: space:cobblestone-street |
| 110583 | Isolated House | Village_Timber | the layout draws its room 110583 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110627 110628 | Inside a Farmhouse | Farmhouse | the layout draws its room 110627 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 110630 | Well-kept House | Elven_Cottage | its rooms are part of a larger place: space:cobblestone-street |
| 110638 | Fish Shop | Elven_Cottage | its rooms are part of a larger place: space:cobblestone-street |
| 110721 | Small Farmhouse | Farmhouse | its rooms are part of a larger place: space:small-farmhouse |
| 110723 | Large Barn | Large_Barn | its rooms are part of a larger place: space:small-farmhouse |
| 110974 110975 110976 110999 | An Old Decaying Farmhouse | House_Ruined | the layout draws its room 110974 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 112802 | Home of a Pony Breeder | Village_Timber | its rooms and its doorstep 112803 are one place the rules found (space:home-of-a-pony-breeder): a space would take the doorstep off the land |
| 113199 | Deteriorating Hut | Ruined_Cabin | its rooms are part of a larger place: space:broken-hilltop |
| 113200 | Crude Tent | Large_Tent | its rooms are part of a larger place: space:broken-hilltop |
| 113201 | Inside a Large Tent | Large_Tent | its rooms are part of a larger place: space:broken-hilltop |
| 113746 | Ruined Farmhouse | House_Ruined | a hand placed its room 113746 (a map edit's position or size): a space would drop that line; the land under it is not level (3.53 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 115999 | Watchtower | Tower_Small_Mannish | no dry compass way in from outside (its ways: down) |
| 116009 | Stables | Small_Shed | a hand placed its room 116009 (a map edit's position or size): a space would drop that line |
| 116125 | Goatherd's Hut | Small_Cabin | the layout draws its room 116125 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 116651 | Farm Stables | Small_Shed | the layout draws its room 116651 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 116655 116656 | Farmhouse | Ruined_Stone_Cottage | the layout draws its room 116655 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 116897 | Small Enclosed Shed | Small_Shed | the layout draws its room 116897 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 117057 | Forsaken Inn | Village_Timber | the layout draws its room 117057 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 117162 | Abandoned Hut | Ruined_Cabin | the layout draws its room 117162 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 117248 | Forest Shelter | Village_Timber | the layout draws its room 117248 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 117319 | Dusty Barn | Barn | the layout draws its room 117319 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 117320 117321 | Well-kept Kitchen | Timbered_House | the layout draws its room 117320 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.86 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 117589 117590 117591 117592 | Rickety Residence | House_Ruined | the layout draws its room 117589 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 117867 | Pipeweed Barn | Large_Barn | its rooms are part of a larger place: space:field-of-pipe-weed |
| 118007 | Lumberjack's Hut | Small_Cabin | the layout draws its room 118007 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 118028 | Bandit's Hideout | Village_Timber | the layout draws its room 118028 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |
| 118091 118092 118093 118094 | Crop Storage | Small_Shed | its rooms are part of a larger place: space:fields-of-combe |
| 118095 118096 | Log Preparation Site | Village_Timber | its rooms are part of a larger place: space:fields-of-combe |
| 118112 | Overgrown Green Barn | Barn | its rooms are part of a larger place: space:dirt-road |
| 118122 118123 | Thatched-roof Cottage | Cosy_Hut | its rooms are part of a larger place: space:dirt-road |
| 118126 | The Crooked Crocus | Village_Timber | its rooms are part of a larger place: space:dirt-road |
| 118139 | Stables of Combe | Small_Shed | its rooms are part of a larger place: space:fields-of-combe |
| 118154 | Cow Shed | Small_Shed | its rooms are part of a larger place: space:fields-of-combe |
| 118155 | Tool Shed | Small_Shed | its rooms are part of a larger place: space:field-of-pipe-weed; the land under it is not level (0.73 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 118156 | Farmer's House | Timbered_House | its rooms are part of a larger place: space:fields-of-combe |
| 118157 | Blue Trout Inn | Timbered_House | its rooms are part of a larger place: space:fields-of-combe |
| 118164 | Cosy Cabin | Small_Cabin | its rooms are part of a larger place: space:field-of-pipe-weed |
| 118314 | Smuggler's Hovel | Small_Cabin | no dry compass way in from outside (its ways: south) |
| 118627 | Dusty Old Cabin | Ruined_Cabin | the layout draws its room 118627 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (0.65 off its door's floor, walk limit 0.6): it waits for a pad where it stands |
| 119049 119050 | Dilapitated Outhouse | Ruined_Cabin | no dry compass way in from outside (its ways: down, east, up) |
| 119647 | The Nasty Mewlip's Inn | Village_Timber | a hand placed its room 119647 (a map edit's position or size): a space would drop that line |
| 119764 | The Chamber of Secrets | Elven_House | it stands by a town: its place in the town's layout stays |
| 121320 | Inside a Decaying Building | Ruined_Cabin | the layout draws its room 121320 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it |

## The hard pads (a level pad of 0.8 of the room would move the land over 3.1)

| Rooms | Name | Land moved (census) | Land there | Answer | Seat: fill / cut |
|---|---|---:|---|---|---|
| 744 | Above a Mine Entrance | 3.12 | hills/mountains; land in the room 23.6 to 29.3 | left out: a hand placed its room 744 (a map edit's position or size): a space would drop that line; the land under it is not level (3.12 off its door's floor, walk limit 0.6): it waits for a pad where it stands | - |
| 4765 18046 18047 | Left Wing of a Dunadan Mansion | 3.40 | field; land in the room 3.4 to 4.8 | left out: a hand line already holds this place (space:left-wing-of-a-dunadan-mansion): a hand's work is not overwritten; the land under it is not level (3.40 off its door's floor, walk limit 0.6): it waits for a pad where it stands | - |
| 7298 | The Hunter's Lodge | 7.62 | field; land in the room 20.7 to 28.7 | left out: the layout draws its room 7298 on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it; the land under it is not level (7.62 off its door's floor, walk limit 0.6): it waits for a pad where it stands | - |
| 7730 | Small Hut | 4.29 | hills/mountains; land in the room 28.4 to 31.5 | left out: a hand placed its room 7730 (a map edit's position or size): a space would drop that line; the land under it is not level (4.29 off its door's floor, walk limit 0.6): it waits for a pad where it stands | - |
| 8343 | Animal Pen | 26.92 | mountains; land in the room 33.0 to 63.1 | left out: a hand placed its room 8343 (a map edit's position or size): a space would drop that line | - |
| 12344 12345 | Alkarambar | 3.31 | field; land in the room -0.1 to 7.4 | smaller (-2 along, x0.875) | 2.05 / 1.38 |
| 17330 | Inside of an Ancient Tree | 7.39 | forest; land in the room 3.4 to 14.2 | smaller (+0 along, x0.875) | 0.65 / 2.42 |
| 38004 | Durin's Tower | 20.97 | mountains/tunnel; land in the room 160.2 to 190.0 | left out: a room of space:the-endless-stair, a place the hand rejected: it stays as it is until the hand redoes that place | - |
| 95760 95761 95762 99350 | Under the Causeway | 5.09 | forest/shallow/water; land in the room -3.0 to -0.2 | left out: a hand placed its room 95760 (a map edit's position or size): a space would drop that line | - |
| 109137 | The Outer Threads of the Spider Web | 4.70 | forest; land in the room 6.6 to 6.8 | left out: a hand placed its room 109137 (a map edit's position or size): a space would drop that line | - |
| 109138 | The Outer Threads of the Spider Web | 4.78 | forest; land in the room 6.5 to 6.9 | left out: a hand placed its room 109138 (a map edit's position or size): a space would drop that line | - |
| 109193 | The Outer Threads of the Spider Web | 4.61 | forest; land in the room 6.7 to 6.8 | left out: a hand placed its room 109193 (a map edit's position or size): a space would drop that line | - |
| 110034 | Within an Old Oak | 10.74 | forest; land in the room -1.5 to 3.5 | left out: the layout stands its room 110034 on storey 1 at 66,-76, not at its map cell: as a space's room it would come down onto the land; the land under it is not level (10.74 off its door's floor, walk limit 0.6): it waits for a pad where it stands | - |
| 113746 | Ruined Farmhouse | 3.53 | field/indoors; land in the room 4.9 to 10.1 | left out: a hand placed its room 113746 (a map edit's position or size): a space would drop that line; the land under it is not level (3.53 off its door's floor, walk limit 0.6): it waits for a pad where it stands | - |

## Every building

| Rooms | Name | Wave | Place | Front way | Type | Seat | Other ways in |
|---|---|---:|---|---|---|---|---|
| 126 | Inside a Hunter's Cabin | 1 | instance | 125 west | Small_Cabin | as it stands | - |
| 438 | Inside a Small Shack | 1 | instance | 437 east | Ruined_Cabin | as it stands | - |
| 581 582 | Shepherdess' Home | 3 | instance | 580 south | Village_Timber | smaller | - |
| 825 826 827 828 | Inside the Old Lodge | 3 | instance | 815 north | House_Ruined | as it stands | - |
| 856 | Inside the Barn | 1 | instance | 857 north | Barn | as it stands | 855 west |
| 878 | A Dwarven Home | 1 | instance | 877 west | Village_Timber | as it stands | - |
| 973 | A Small Hut | 1 | instance | 972 west | Small_Cabin | as it stands | - |
| 1152 | Shelter | 1 | instance | 1151 east | Timbered_House | as it stands | - |
| 1389 | Hay Storage | 1 | instance | 1358 south | Village_Timber | as it stands | - |
| 1390 | A Small Stable | 1 | instance | 1359 south | Small_Shed | as it stands | - |
| 1396 | An Outhouse | 1 | instance | 1393 east | Small_Shed | as it stands | - |
| 1483 | Elven Farm House | 1 | instance | 1482 south | Farmhouse | as it stands | - |
| 1983 | In a Tree House | 1 | instance | 17882 west | Treehouse | as it stands | - |
| 2044 | A Hut | 1 | instance | 1998 south | Small_Cabin | as it stands | - |
| 2069 | A Crumbling House | 1 | instance | 2070 west | Ruined_Cabin | as it stands | 2067 south, 2072 north |
| 2205 2206 2207 2208 | In a Hobbit Hole | 3 | instance | 1896 north | Hobbit_Two_Wing | as it stands | 2212 south |
| 3304 | The Pony Stall | 1 | instance | 3275 south | Village_Timber | as it stands | - |
| 4644 | Blackened Hut | 1 | instance | 4646 south | Ruined_Cabin | as it stands | - |
| 4750 | Farmer's Hut | 1 | instance | 115031 north | Small_Cabin | as it stands | - |
| 4975 17988 119718 | The Entrance Hall | 1 | instance | 4976 south | House_Ruined | as it stands | - |
| 5497 5498 | Sagging Shack | 1 | instance | 5496 west | Ruined_Cabin | as it stands | - |
| 5514 | Sagging Shack | 1 | instance | 5496 north | Ruined_Cabin | as it stands | - |
| 7360 | Troll's Hideout | 1 | instance | 7366 south | Village_Timber | slid along the side | - |
| 7817 7819 7820 | An Abandoned Hut | 3 | instance | 7816 east | Ruined_Cabin | as it stands | - |
| 10960 | A Small Cottage | 1 | instance | 10959 east | Ruined_Cabin | as it stands | - |
| 10966 11018 11019 11020 +7 | A Prison Cell | 3 | instance | 10969 north | tower | as it stands | - |
| 10991 | A Dirty Cabin | 1 | instance | 10995 west | Small_Cabin | as it stands | - |
| 11030 | Inside a Large Barn | 1 | instance | 11029 south | Large_Barn | as it stands | - |
| 11099 11146 | Ruined Inn | 1 | instance | 10525 west | House_Ruined | as it stands | 11100 east |
| 11106 | Collapsed Barn | 1 | instance | 11111 south | Barn | as it stands | 11107 west |
| 11110 11145 | Decayed Farm House | 1 | instance | 11111 north | Farmhouse | as it stands | - |
| 11288 11350 | Farmer's House | 1 | instance | 11285 east | Village_Timber | as it stands | 11290 west |
| 11289 | Large Red Barn | 1 | instance | 11293 east | Large_Barn | as it stands | - |
| 11308 | Inside a Decaying Tree | 1 | instance | 11307 south | Single_Tree_Hollow_Old | as it stands | - |
| 11323 | Village Clothery | 1 | instance | 11322 south | Treehouse | as it stands | - |
| 11814 | Inside the Ruined Building | 1 | instance | 11809 north | Temple_Ancient_Stone | as it stands | - |
| 11935 | In a Dusty Barn | 1 | instance | 99313 north | Barn | as it stands | 11928 south |
| 12035 | Inside the Shed | 1 | instance | 11365 west | Small_Shed | as it stands | - |
| 12198 | Inside an Abandoned House | 1 | instance | 12197 north | Ruined_Stone_Cottage | as it stands | 12330 east |
| 12344 12345 | Alkarambar | 1 | instance | 12343 north | Temple_Ancient_Stone | smaller | - |
| 12558 | A Downcast Shelter | 1 | instance | 12557 east | Ruined_Cabin | as it stands | - |
| 12686 | Hut in the Grasslands | 1 | instance | 12682 east | Small_Cabin | as it stands | 12684 south, 12687 north, 12884 west |
| 12893 12892 | The Chief's Tent | 1 | instance | 12896 north | Large_Tent | as it stands | - |
| 12969 12970 | A Ruined Watchtower | 1 | instance | 13143 west | tower | as it stands | - |
| 13125 | A Hunter's Cabin | 1 | instance | 13124 east | Small_Cabin | as it stands | - |
| 13150 | An Abandoned Tavern | 1 | instance | 13149 north | Ruined_Cabin | as it stands | 119633 south |
| 13880 | Inside an Old Cabin | 1 | instance | 13879 east | Ruined_Cabin | as it stands | - |
| 14034 14035 14036 | Ruined Tower | 3 | instance | 14019 north | tower | as it stands | - |
| 14358 | A Poorly Built Hideaway | 1 | instance | 14356 west | Village_Timber | as it stands | - |
| 15120 15121 | The Huge Wooden Building | 1 | instance | 15104 south | Village_Timber | as it stands | - |
| 15697 15698 15699 | Ground Floor of a Ruined Tower | 3 | instance | 15687 west | tower | inside the doorstep room | - |
| 15920 | Abandoned Farm | 1 | instance | 15923 south | Ruined_Cabin | as it stands | - |
| 16852 | Inside the Barn | 1 | instance | 16853 west | Barn | as it stands | 16862 north |
| 17330 | Inside of an Ancient Tree | 1 | instance | 17329 east | Tree_Trunk_Giant_Chamber | smaller | - |
| 17336 | The Entrance to the Flower Garden | 1 | instance | 3273 south | Timbered_House | as it stands | 3275 north |
| 17933 17934 17935 | A Small Rotten Hut | 3 | instance | 9944 west | Ruined_Cabin | as it stands | - |
| 18541 18542 18543 | A Small Barn | 1 | instance | 18545 west | Barn | as it stands | 18540 west |
| 18573 18766 18822 | Weed-filled Courtyard | 1 | instance | 18821 west | Barn | as it stands | 18572 east |
| 18765 96195 | Inside a Decrepit Dwelling | 1 | instance | 18572 south | Ruined_Cabin | as it stands | - |
| 18767 | A Large Dwelling | 1 | instance | 18768 south | Village_Timber | as it stands | - |
| 18769 | In a Small Farm House | 1 | instance | 18768 north | Farmhouse | as it stands | - |
| 21418 21419 21421 21422 +8 | A Shabby Stone Well | 3 | instance | 21270 west | Small_Shed | smaller | - |
| 75954 75955 75956 75957 +3 | Inside a Ruined Tower | 3 | instance | 5284 north | tower | inside the doorstep room | - |
| 78446 78447 | A Small Barn | 3 | instance | 14379 north | Barn | as it stands | 116167 south |
| 98916 98917 98920 98921 | A Small House | 3 | instance | 98914 south | House_Ruined | as it stands | 98918 north |
| 103449 | A Shelter Cluttered with Goods | 1 | instance | 114524 south | Timbered_House | as it stands | - |
| 105523 105524 105525 | Ruins of a Building | 3 | instance | 105522 north | House_Ruined | as it stands | - |
| 107232 | Inside the Hive | 1 | instance | 107231 south | Trunk_Bee_Hollow | as it stands | - |
| 107236 | Huge, Rotten Trunk | 1 | instance | 107237 south | Single_Tree_Hollow_Old | as it stands | 107235 west, 107238 east |
| 108347 108348 | Winemaker's Hut | 1 | instance | 417 north | Small_Cabin | as it stands | - |
| 109988 | Hideout inside a Tree | 1 | instance | 109989 north | Tree_Trunk_Giant_Chamber | as it stands | - |
| 112678 | Hunter's Cabin | 1 | instance | 112668 south | Small_Cabin | as it stands | 112653 east |
| 113042 113043 113044 113046 +4 | Common Room of The Foaming Mug | 1 | instance | 114553 north | Timbered_House | as it stands | 113041 west |
| 113059 | Blacksmith's Workshop | 1 | instance | 116566 south | Village_Timber | as it stands | 119767 east |
| 113070 | In a Pigsty | 1 | instance | 113066 south | Small_Shed | as it stands | - |
| 113072 | Low Stone Cabin | 1 | instance | 113060 south | Small_Cabin | as it stands | - |
| 113080 | Pungent Herbal Store | 1 | instance | 113054 east | Timbered_House | as it stands | - |
| 113683 | Black Hill Stables | 1 | instance | 114553 east | Small_Shed | as it stands | 113041 south, 113684 west |
| 113693 | Simple Home | 1 | instance | 113052 west | Village_Timber | as it stands | - |
| 113698 | Wooden Farm House | 1 | instance | 113696 north | Farmhouse | as it stands | - |
| 113702 | One-room Farmhouse | 1 | instance | 113701 north | Farmhouse | as it stands | - |
| 113703 113704 113705 | Inside an Old Windmill | 1 | instance | 113076 north | Village_Timber | as it stands | - |
| 113706 113707 | Lofty Timbered Barn | 1 | instance | 113063 west | Large_Barn | as it stands | 113066 west |
| 113742 | Ruined Hut | 1 | instance | 113741 east | Ruined_Cabin | as it stands | - |
| 113778 113779 113780 113781 | Stone Cottage | 3 | instance | 113777 north | Cosy_Hut | as it stands | - |
| 116579 17816 17817 17818 +15 | Green Street | 3 | instance | 1855 south | Hobbit_Great | as it stands | 1856 north |
| 117262 | Wooden Hut | 1 | instance | 117263 east | Small_Cabin | as it stands | - |
| 118419 | Ruined Farmhouse | 1 | instance | 118420 south | Ruined_Stone_Cottage | as it stands | 118414 north, 118418 east |
| 119766 | Retired Warrior's Home | 1 | instance | 116566 west | Timbered_House | as it stands | 119767 north |
| 119768 | Cluttered Traveller's Shop | 1 | instance | 114553 south | Village_Timber | as it stands | - |
| 120206 | Old Barn | 1 | instance | 7333 east | Barn | as it stands | - |
