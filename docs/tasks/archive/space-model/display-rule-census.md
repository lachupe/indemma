# FEAT.92 census: the spaces the rooms rule changes

Written 2026-10-23 by `tools/display_rule_census.gd` (MUME3D_DISPLAY_RULE=fit and =rooms) on main d9bd89c2e + feat92/hand-round
84b31c444 (the user's seven display lines and the two one-instance zones applied), compared by
`tools/display_rule_census.py --list --layout --arrows` (dumps in the desktop's ~/mume/storage/tmp/feat83-step9/m4).
Area: the area of the room the front way is taken from ("" where it has none). A space a hand's `display` settles is
never changed. Kept as today: CITY ways in, spaces holding other spaces (villages), "in place", towers, and a nested
place of 4+ rooms that fits its parent well (scale 0.5 or more, no storey fallen back). Nested verdicts: clear-miniature,
clear-instance, borderline (the user's look decides) or settled (a hand's display).

198 of 1301 spaces change display

| change | spaces |
|---|---|
| portal -> miniature (rooms in one cell) | 108 |
| miniature -> portal (too many rooms for a cell) | 81 |
| portal -> miniature (fit under its anchor) | 7 |
| miniature -> portal (no cell holds its rooms) | 1 |
| miniature -> portal (fit under its anchor) | 1 |

| family | to miniature | to instance |
|---|---|---|
| cave | 91 | 39 |
| patch | 9 | 22 |
| house | 9 | 14 |
| enclosed | 6 | 2 |
| tower | 0 | 2 |
| space | 0 | 2 |
| compact | 0 | 1 |
| keep | 0 | 1 |

| area | to miniature | to instance |
|---|---|---|
| the Road to Tharbad | 12 | 9 |
| the Northern Anduin Vale | 13 | 5 |
| the Ancient Broken Road | 12 | 3 |
| - | 10 | 3 |
| the Lorien Surroundings | 6 | 7 |
| the Misty Mountains | 8 | 4 |
| Eregion | 6 | 4 |
| the Central Anduin Vale | 5 | 5 |
| the Ettenmoors | 4 | 6 |
| the Tower Hills | 7 | 1 |
| the Old East Road | 3 | 4 |
| Southern Mirkwood | 3 | 4 |
| the Old Forest Road | 5 | 1 |
| the Lhun Valley | 2 | 4 |
| the Road to Fornost | 4 | 2 |
| the Shire | 2 | 3 |
| the Grey Havens | 3 | 1 |
| Lorien | 1 | 3 |
| Dunland | 2 | 2 |
| the Road to Grey Havens | 1 | 3 |
| Emyn-nu-Fuin | 1 | 3 |
| Fangorn | 3 | 1 |
| the Trollshaws | 0 | 2 |
| the Gladden Fields | 1 | 0 |
| Isengard | 0 | 1 |
| the Redhorn Pass | 1 | 0 |
| the Swanfleet | 0 | 1 |
| Rohan | 0 | 1 |

| space | name | area | rooms | before | after |
|---|---|---|---|---|---|
| space:a-shallow-cave | A Shallow Cave |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-small-cave | A Small Cave |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:an-old-guarding-cave | An Old Guarding Cave |  | 2 | portal (fit) | miniature (rooms in one cell) |
| space:below-an-overhang | Below an Overhang |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:cave-under-the-forest | Cave under the Forest |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:crumbling-cavern | Crumbling Cavern |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:deep-damp-cave-in-a-hillside | Deep, Damp Cave in a Hillside |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:dismal-cavern | Dismal Cavern |  | 1 | portal (fit) | miniature (rooms in one cell) |
| space:escape-passage | Escape Passage |  | 10 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:small-cave-2 | Small Cave |  | 3 | portal (fit) | miniature (rooms in one cell) |
| space:the-lorien-surroundings-2 | The Lorien Surroundings |  | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:the-shire | The Shire |  | 9 | miniature (fit) | portal (too many rooms for a cell) |
| space:whitewashed-kitchen | Whitewashed Kitchen |  | 2 | portal (behind a door) | miniature (rooms in one cell) |
| space:a-small-barn | A Small Barn | Dunland | 2 | portal (behind a door) | miniature (rooms in one cell) |
| space:front-hall | Front Hall | Dunland | 6 | miniature (a small building) | portal (too many rooms for a cell) |
| space:inside-a-cave | Inside a Cave | Dunland | 1 | portal (fit) | miniature (rooms in one cell) |
| space:private-tomb | Private Tomb | Dunland | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:dark-cave | Dark Cave | Emyn-nu-Fuin | 29 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:nether-route | Nether Route | Emyn-nu-Fuin | 52 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:root-lined-cave | Root-lined Cave | Emyn-nu-Fuin | 1 | portal (fit) | miniature (rooms in one cell) |
| space:whispering-grotto | Whispering Grotto | Emyn-nu-Fuin | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:a-dark-pit | A Dark Pit | Eregion | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:a-small-cave-2 | A Small Cave | Eregion | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-waiting-room | A Waiting Room | Eregion | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:an-underground-beach | An Underground Beach | Eregion | 2 | portal (fit) | miniature (rooms in one cell) |
| space:damp-cave-3 | Damp Cave | Eregion | 1 | portal (fit) | miniature (rooms in one cell) |
| space:entrance-of-a-tomb | Entrance of a Tomb | Eregion | 3 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:inside-a-small-stone-dwelling | Inside a Small Stone Dwelling | Eregion | 1 | portal (fit) | miniature (rooms in one cell) |
| space:large-cave-in-a-hillside | Large Cave in a Hillside | Eregion | 2 | portal (fit) | miniature (rooms in one cell) |
| space:tunnel-under-the-cemetery | Tunnel under the Cemetery | Eregion | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:underground-lake-2 | Underground Lake | Eregion | 10 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:decaying-tunnel | Decaying Tunnel | Fangorn | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:dirty-cave | Dirty Cave | Fangorn | 2 | portal (fit) | miniature (rooms in one cell) |
| space:dried-up-stream | Dried Up Stream | Fangorn | 2 | portal (fit) | miniature (rooms in one cell) |
| space:inside-a-dark-and-damp-cave | Inside a Dark and Damp Cave | Fangorn | 3 | portal (fit) | miniature (rooms in one cell) |
| space:beginning-of-a-dike | Beginning of a Dike | Isengard | 8 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:a-natural-cavern | A Natural Cavern | Lorien | 1 | portal (fit) | miniature (rooms in one cell) |
| space:among-the-stalactites | Among the Stalactites | Lorien | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:drier-cavern | Drier Cavern | Lorien | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:the-crown-talan | The Crown Talan | Lorien | 7 | miniature (fit over its anchor) | portal (too many rooms for a cell) |
| space:inside-the-watchtower | Inside the Watchtower | Rohan | 4 | miniature (fit) | portal (too many rooms for a cell) |
| space:animal-burrow | Animal Burrow | Southern Mirkwood | 1 | portal (fit) | miniature (rooms in one cell) |
| space:dark-cave-6 | Dark Cave | Southern Mirkwood | 1 | portal (fit) | miniature (rooms in one cell) |
| space:hidden-orkish-outpost | Hidden Orkish Outpost | Southern Mirkwood | 14 | miniature (fit) | portal (too many rooms for a cell) |
| space:lair-of-the-hill-trolls | Lair of the Hill Trolls | Southern Mirkwood | 1 | portal (fit) | miniature (rooms in one cell) |
| space:narrow-crack | Narrow Crack | Southern Mirkwood | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:rough-troll-tunnel | Rough Troll Tunnel | Southern Mirkwood | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:vast-underground-cavern | Vast Underground Cavern | Southern Mirkwood | 12 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:a-dry-cave | A Dry Cave | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-small-earth-chamber | A Small Earth Chamber | the Ancient Broken Road | 3 | portal (fit) | miniature (rooms in one cell) |
| space:burrow | Burrow | the Ancient Broken Road | 1 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:damp-cave | Damp Cave | the Ancient Broken Road | 8 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:dark-cave-4 | Dark Cave | the Ancient Broken Road | 2 | portal (fit) | miniature (rooms in one cell) |
| space:dark-den | Dark Den | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:dark-musty-lair | Dark, Musty Lair | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:dry-cave-3 | Dry Cave | the Ancient Broken Road | 2 | portal (fit) | miniature (rooms in one cell) |
| space:small-cave-5 | Small Cave | the Ancient Broken Road | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:smelly-cavern | Smelly Cavern | the Ancient Broken Road | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:stale-pit | Stale Pit | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:trollhome | Trollhome | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:watery-cave-3 | Watery Cave | the Ancient Broken Road | 2 | portal (fit) | miniature (rooms in one cell) |
| space:web-draped-grotto | Web-draped Grotto | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:worked-cave | Worked Cave | the Ancient Broken Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:abandoned-storage-room | Abandoned Storage Room | the Central Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:an-old-decaying-farmhouse | An Old Decaying Farmhouse | the Central Anduin Vale | 4 | miniature (a small building) | portal (too many rooms for a cell) |
| space:cave-entrance-2 | Cave Entrance | the Central Anduin Vale | 2 | portal (fit) | miniature (rooms in one cell) |
| space:entangled-bushes | Entangled Bushes | the Central Anduin Vale | 6 | miniature (fit) | portal (too many rooms for a cell) |
| space:entry-cave | Entry Cave | the Central Anduin Vale | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:inside-a-trunk-2 | Inside a Trunk | the Central Anduin Vale | 1 | miniature (fit under its anchor) | portal (fit under its anchor) |
| space:ruins-of-a-building | Ruins of a Building | the Central Anduin Vale | 3 | portal (fit) | miniature (rooms in one cell) |
| space:small-tunnel | Small Tunnel | the Central Anduin Vale | 8 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:under-the-hill | Under the Hill | the Central Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:underground-camp-site | Underground Camp Site | the Central Anduin Vale | 3 | portal (fit) | miniature (rooms in one cell) |
| space:alley | Alley | the Ettenmoors | 16 | miniature (fit) | portal (too many rooms for a cell) |
| space:cave-6 | Cave | the Ettenmoors | 1 | portal (fit) | miniature (rooms in one cell) |
| space:cave-under-the-bridge | Cave under the Bridge | the Ettenmoors | 1 | portal (fit) | miniature (rooms in one cell) |
| space:earth-tunnel | Earth Tunnel | the Ettenmoors | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:escape-passage-2 | Escape Passage | the Ettenmoors | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:filthy-cave | Filthy Cave | the Ettenmoors | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:troll-hole | Troll Hole | the Ettenmoors | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:tunnel-under-the-wall | Tunnel under the Wall | the Ettenmoors | 2 | portal (fit) | miniature (rooms in one cell) |
| space:valley-floor | Valley Floor | the Ettenmoors | 30 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:wide-crack-in-the-cliff | Wide Crack in the Cliff | the Ettenmoors | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-restored-hobbit-hole | A Restored Hobbit Hole | the Gladden Fields | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-damp-tunnel | A Damp Tunnel | the Grey Havens | 2 | portal (fit) | miniature (rooms in one cell) |
| space:broad-cave | Broad Cave | the Grey Havens | 2 | portal (fit) | miniature (rooms in one cell) |
| space:corridor-by-massive-metal-doors | Corridor by Massive Metal Doors | the Grey Havens | 26 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:crude-chamber | Crude Chamber | the Grey Havens | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-steep-staircase | A Steep Staircase | the Lhun Valley | 9 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:cold-cellar | Cold Cellar | the Lhun Valley | 2 | portal (fit) | miniature (rooms in one cell) |
| space:dense-forest | Dense Forest | the Lhun Valley | 5 | miniature (fit) | portal (too many rooms for a cell) |
| space:mine-shaft | Mine Shaft | the Lhun Valley | 9 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:moist-cave | Moist Cave | the Lhun Valley | 3 | portal (a delving) | miniature (rooms in one cell) |
| space:old-outpost | Old Outpost | the Lhun Valley | 7 | miniature (fit) | portal (too many rooms for a cell) |
| space:a-small-stone-building | A Small Stone Building | the Lorien Surroundings | 3 | portal (fit) | miniature (rooms in one cell) |
| space:cavernous-roots | Cavernous Roots | the Lorien Surroundings | 6 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:in-a-cave-behind-the-waterfall | In a Cave behind the Waterfall | the Lorien Surroundings | 1 | portal (fit) | miniature (rooms in one cell) |
| space:inside-the-cairn | Inside the Cairn | the Lorien Surroundings | 2 | portal (fit) | miniature (rooms in one cell) |
| space:intertwined-paths-in-the-forest | Intertwined Paths in the Forest | the Lorien Surroundings | 6 | miniature (fit) | portal (too many rooms for a cell) |
| space:on-top-of-the-barn | On Top of the Barn | the Lorien Surroundings | 5 | miniature (fit over its anchor) | portal (too many rooms for a cell) |
| space:ruined-mill | Ruined Mill | the Lorien Surroundings | 4 | miniature (a small building) | portal (too many rooms for a cell) |
| space:smelly-chamber | Smelly Chamber | the Lorien Surroundings | 3 | portal (fit) | miniature (rooms in one cell) |
| space:steep-gravel-passageway | Steep Gravel Passageway | the Lorien Surroundings | 6 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:the-cellar | The Cellar | the Lorien Surroundings | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:the-overgrown-cave | The Overgrown Cave | the Lorien Surroundings | 1 | portal (fit) | miniature (rooms in one cell) |
| space:underground-entrance | Underground Entrance | the Lorien Surroundings | 3 | portal (fit) | miniature (rooms in one cell) |
| space:underground-tunnel | Underground Tunnel | the Lorien Surroundings | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:a-deep-rocky-hole | A Deep Rocky Hole | the Misty Mountains | 1 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:an-abandoned-hut | An Abandoned Hut | the Misty Mountains | 3 | portal (a delving) | miniature (rooms in one cell) |
| space:burned-forest | Burned Forest | the Misty Mountains | 9 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:cavern-in-the-grey-mountains | Cavern in the Grey Mountains | the Misty Mountains | 1 | portal (fit) | miniature (rooms in one cell) |
| space:inside-the-mountain | Inside the Mountain | the Misty Mountains | 3 | portal (a delving) | miniature (rooms in one cell) |
| space:miserable-cave | Miserable Cave | the Misty Mountains | 1 | portal (fit) | miniature (rooms in one cell) |
| space:mountain-stream | Mountain Stream | the Misty Mountains | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:path-under-the-mountains | Path under the Mountains | the Misty Mountains | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:sloping-corridor | Sloping Corridor | the Misty Mountains | 32 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:smelly-cave-2 | Smelly Cave | the Misty Mountains | 3 | portal (a delving) | miniature (rooms in one cell) |
| space:troll-lair | Troll Lair | the Misty Mountains | 2 | portal (fit) | miniature (rooms in one cell) |
| space:under-the-mountain | Under the Mountain | the Misty Mountains | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-bear-s-cave-in-the-ridge | A Bear's Cave in the Ridge | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-cold-wet-grotto | A Cold, Wet Grotto | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-dark-forest-chapel | A Dark Forest Chapel | the Northern Anduin Vale | 2 | portal (fit) | miniature (rooms in one cell) |
| space:a-dusty-entrance-hall | A Dusty Entrance Hall | the Northern Anduin Vale | 6 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:a-farmer-s-hut | A Farmer's Hut | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-natural-cavern-2 | A Natural Cavern | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-shadowed-cave | A Shadowed Cave | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-shadowy-lair | A Shadowy Lair | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-small-rotten-hut | A Small Rotten Hut | the Northern Anduin Vale | 3 | portal (fit) | miniature (rooms in one cell) |
| space:a-wholesome-cave-inside-the-carrock | A Wholesome Cave inside the Carrock | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:an-ancient-cellar | An Ancient Cellar | the Northern Anduin Vale | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:damp-cave-2 | Damp Cave | the Northern Anduin Vale | 1 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:exposed-roots | Exposed Roots | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:inside-the-farmstead | Inside the Farmstead | the Northern Anduin Vale | 13 | miniature (fit) | portal (too many rooms for a cell) |
| space:large-cave | Large Cave | the Northern Anduin Vale | 3 | portal (fit) | miniature (rooms in one cell) |
| space:ruins-of-a-house | Ruins of a House | the Northern Anduin Vale | 6 | miniature (fit) | portal (too many rooms for a cell) |
| space:the-red-deer-cemetery | The Red Deer Cemetery | the Northern Anduin Vale | 1 | portal (fit) | miniature (rooms in one cell) |
| space:trail-to-a-farm | Trail to a Farm | the Northern Anduin Vale | 9 | miniature (fit) | portal (too many rooms for a cell) |
| space:a-musty-old-room | A Musty Old Room | the Old East Road | 6 | miniature (fit) | portal (too many rooms for a cell) |
| space:bear-den-3 | Bear Den | the Old East Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:cellar-of-a-citadel | Cellar of a Citadel | the Old East Road | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:field-of-pipe-weed | Field of Pipe-weed | the Old East Road | 15 | miniature (fit) | portal (too many rooms for a cell) |
| space:forgotten-cellar | Forgotten Cellar | the Old East Road | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:in-a-small-dry-den | In a Small, Dry Den | the Old East Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:shallow-cave-3 | Shallow Cave | the Old East Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-cramped-earth-tunnel | A Cramped Earth Tunnel | the Old Forest Road | 2 | portal (fit) | miniature (rooms in one cell) |
| space:an-oaken-trunk | An Oaken Trunk | the Old Forest Road | 2 | portal (fit) | miniature (rooms in one cell) |
| space:ghastly-webbed-tunnel | Ghastly Webbed Tunnel | the Old Forest Road | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:hideous-den | Hideous Den | the Old Forest Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:inside-an-earthen-cave | Inside an Earthen Cave | the Old Forest Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:shady-rocky-cavern | Shady, Rocky Cavern | the Old Forest Road | 1 | portal (fit) | miniature (rooms in one cell) |
| space:hidden-tunnel | Hidden Tunnel | the Redhorn Pass | 3 | portal (fit) | miniature (rooms in one cell) |
| space:bear-den-2 | Bear Den | the Road to Fornost | 1 | portal (fit) | miniature (rooms in one cell) |
| space:crystal-cave | Crystal Cave | the Road to Fornost | 2 | portal (fit) | miniature (rooms in one cell) |
| space:mossy-cave | Mossy Cave | the Road to Fornost | 1 | portal (fit) | miniature (rooms in one cell) |
| space:musty-root-cellar | Musty Root Cellar | the Road to Fornost | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:rickety-residence | Rickety Residence | the Road to Fornost | 4 | miniature (a small building) | portal (too many rooms for a cell) |
| space:sticky-cave | Sticky Cave | the Road to Fornost | 1 | portal (fit) | miniature (rooms in one cell) |
| space:cavern-entrance | Cavern Entrance | the Road to Grey Havens | 3 | portal (fit) | miniature (rooms in one cell) |
| space:hidden-passage | Hidden Passage | the Road to Grey Havens | 15 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:muddy-tunnel | Muddy Tunnel | the Road to Grey Havens | 7 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:rocky-cavern | Rocky Cavern | the Road to Grey Havens | 6 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:abandoned-bear-den | Abandoned Bear Den | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:an-old-farmhouse | An Old Farmhouse | the Road to Tharbad | 6 | miniature (fit) | portal (too many rooms for a cell) |
| space:brush-filled-valley | Brush-filled Valley | the Road to Tharbad | 13 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:cluttered-tomb | Cluttered Tomb | the Road to Tharbad | 16 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:dry-clean-tomb | Dry, Clean Tomb | the Road to Tharbad | 1 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:dry-hole | Dry Hole | the Road to Tharbad | 1 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:inside-a-small-barn | Inside a Small Barn | the Road to Tharbad | 3 | portal (behind a door) | miniature (rooms in one cell) |
| space:low-tunnel | Low Tunnel | the Road to Tharbad | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:mossy-cellar | Mossy Cellar | the Road to Tharbad | 3 | portal (fit under its anchor) | miniature (fit under its anchor) |
| space:muddy-bear-den | Muddy Bear Den | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:musky-cavern | Musky Cavern | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:narrow-cavern | Narrow Cavern | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:narrow-chamber-within-a-hill | Narrow Chamber within a Hill | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:rocky-cavern-2 | Rocky Cavern | the Road to Tharbad | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:sandstone-tunnel | Sandstone Tunnel | the Road to Tharbad | 6 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:small-cave-6 | Small Cave | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:smugglers-hiding-place | Smugglers' Hiding Place | the Road to Tharbad | 2 | portal (fit) | miniature (rooms in one cell) |
| space:the-entrance-hall-3 | The Entrance Hall | the Road to Tharbad | 12 | miniature (fit) | portal (too many rooms for a cell) |
| space:tunnel-end | Tunnel End | the Road to Tharbad | 13 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:underground-river | Underground River | the Road to Tharbad | 53 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:wide-fissure | Wide Fissure | the Road to Tharbad | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-hobbit-hole | A Hobbit Hole | the Shire | 2 | portal (behind a door) | miniature (rooms in one cell) |
| space:east-road | East Road | the Shire | 1 | miniature (fit) | portal (no cell holds its rooms) |
| space:foxhole | Foxhole | the Shire | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:the-green-dragon | The Green Dragon | the Shire | 5 | miniature (fit) | portal (too many rooms for a cell) |
| space:the-zarboff-smial | The Zarboff Smial | the Shire | 3 | portal (fit) | miniature (rooms in one cell) |
| space:in-the-corridor | In the Corridor | the Swanfleet | 5 | miniature (fit under its anchor) | portal (too many rooms for a cell) |
| space:cavern-entrance-2 | Cavern Entrance | the Tower Hills | 2 | portal (fit) | miniature (rooms in one cell) |
| space:common-room-of-the-foaming-mug | Common Room of The Foaming Mug | the Tower Hills | 8 | miniature (fit) | portal (too many rooms for a cell) |
| space:damp-cave-4 | Damp Cave | the Tower Hills | 1 | portal (fit) | miniature (rooms in one cell) |
| space:dry-cave-4 | Dry Cave | the Tower Hills | 1 | portal (fit) | miniature (rooms in one cell) |
| space:earthy-cavern | Earthy Cavern | the Tower Hills | 1 | portal (fit) | miniature (rooms in one cell) |
| space:musty-cavern | Musty Cavern | the Tower Hills | 1 | portal (fit) | miniature (rooms in one cell) |
| space:watery-cave | Watery Cave | the Tower Hills | 2 | portal (fit) | miniature (rooms in one cell) |
| space:wolf-den-2 | Wolf Den | the Tower Hills | 1 | portal (fit) | miniature (rooms in one cell) |
| space:a-dirty-livingroom | A Dirty Livingroom | the Trollshaws | 8 | miniature (fit) | portal (too many rooms for a cell) |
| space:a-secret-cave | A Secret Cave | the Trollshaws | 4 | miniature (fit under its anchor) | portal (too many rooms for a cell) |

25 nested spaces the rule changes or keeps for their fit (scale: the fit's in the parent; arrows and jumps: rule off -> on):

| space | name | in | rooms | scale | before | after | arrows | jumps | verdict |
|---|---|---|---|---|---|---|---|---|---|
| space:a-murky-tunnel | A Murky Tunnel | The Lorien Surroundings | 5 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 2 -> 2 | clear-miniature (scale 1.00) |
| space:a-small-cave | A Small Cave | A Protrusion in the Chasms Wall | 1 | 0.44 | portal (fit) | miniature (rooms in one cell) | 0 -> 0 | 2 -> 0 | clear-miniature (scale 0.44) |
| space:a-wholesome-cave-inside-the-carrock | A Wholesome Cave inside the Carrock | A Path Starting at the Foot of the Carrock | 1 | 0.44 | portal (fit) | miniature (rooms in one cell) | 0 -> 0 | 2 -> 0 | clear-miniature (scale 0.44) |
| space:an-underwater-passage | An Underwater Passage | Below the Cliff Wall | 4 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 2 -> 2 | clear-miniature (scale 1.00) |
| space:crop-storage | Crop Storage | Fields of Combe | 4 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:deep-damp-cave-in-a-hillside | Deep, Damp Cave in a Hillside | A Terrace on the Side of the Down | 1 | 0.44 | portal (fit) | miniature (rooms in one cell) | 0 -> 0 | 2 -> 0 | clear-miniature (scale 0.44) |
| space:hall-of-heroes | Hall of Heroes | Hall of Heroes | 6 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 4 -> 4 | clear-miniature (scale 1.00) |
| space:kitchen | Kitchen | Path to the Bandit Camp | 4 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:mustering-grounds | Mustering Grounds | Eyot in the Isen | 8 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:natural-tunnel | Natural Tunnel | Shabby Building | 24 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 6 -> 6 | clear-miniature (scale 1.00) |
| space:passage | Passage | Angmar | 13 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:rat-s-nest | Rat's Nest | Inside a Tidy Farmhouse | 10 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 2 -> 2 | clear-miniature (scale 1.00) |
| space:ruined-hall | Ruined Hall | Ruins of a Keep | 4 | 1.00 | miniature (fit over its anchor) | miniature (fits its parent well) | 0 -> 0 | 2 -> 2 | clear-miniature (scale 1.00) |
| space:scorched-mansion | Scorched Mansion | The Burned Down Village | 7 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:south-fort-courtyard | South Fort Courtyard | Eyot in the Isen | 6 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:spacious-tent | Spacious Tent | Before a Large Tent | 5 | 0.67 | miniature (hand) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | settled (a hand's display, miniature) |
| space:stone-guard-house | Stone Guard House | Trail in the Camp | 4 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:stone-walled-corridor-2 | Stone-walled Corridor | Stone-walled Corridor | 7 | 0.67 | miniature (hand) | miniature (fits its parent well) | 2 -> 2 | 0 -> 0 | settled (a hand's display, miniature) |
| space:the-catacombs | The Catacombs | The Old Forest | 37 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:the-corridor-2 | The Corridor | Under an Overhang | 15 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 2 -> 2 | clear-miniature (scale 1.00) |
| space:the-hall-of-quests | The Hall of Quests | Antti's Summer Cottage near Warrens | 7 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:the-main-room | The Main Room | The Old Forest | 5 | 1.00 | miniature (fit over its anchor) | miniature (fits its parent well) | 0 -> 0 | 2 -> 2 | clear-miniature (scale 1.00) |
| space:underground-lake | Underground Lake | Broken Hilltop | 12 | 1.00 | miniature (fit under its anchor) | miniature (fits its parent well) | 0 -> 0 | 3 -> 3 | clear-miniature (scale 1.00) |
| space:well-kept-stable-2 | Well Kept Stable | Overgrown Cart Path | 4 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |
| space:wooden-barn | Wooden Barn | Barnyard | 4 | 1.00 | miniature (fit) | miniature (fits its parent well) | 0 -> 0 | 0 -> 0 | clear-miniature (scale 1.00) |

clear-miniature 23, settled 2

31 spaces whose hand display differs from what the rule would say (the hand wins):

| space | name | area | rooms | hand | rule |
|---|---|---|---|---|---|
| space:a-flooded-tunnel | A Flooded Tunnel |  | 3 | portal | miniature (rooms in one cell) |
| space:a-space-in-dunland-2 | Dunlending Settlement |  | 5 | miniature | portal (too many rooms for a cell) |
| space:cobblestone-street | Cobblestone Street |  | 8 | miniature | portal (too many rooms for a cell) |
| space:northern-entrance-of-the-last-homely-home | Northern Entrance of the Last Homely Home |  | 26 | miniature | portal (too many rooms for a cell) |
| space:rock-covered-corridor | Rock-covered Corridor |  | 3 | portal | miniature (rooms in one cell) |
| space:tidy-hobbit-hole | Tidy Hobbit Hole | Bree | 1 | portal | miniature (rooms in one cell) |
| space:beneath-the-mountain-pass | Beneath the Mountain Pass | Dunland | 1 | miniature | portal (no cell holds its rooms) |
| space:in-a-cramped-tunnel | In a Cramped Tunnel | the Lorien Surroundings | 2 | portal | miniature (rooms in one cell) |
| space:a-crude-camp | A Crude Camp | the Misty Mountains | 1 | miniature | portal (no cell holds its rooms) |
| space:a-steep-slope | A Steep Slope | the Misty Mountains | 22 | miniature | portal (too many rooms for a cell) |
| space:dark-cave-5 | Dark Cave | the Misty Mountains | 1 | portal | miniature (rooms in one cell) |
| space:dry-cave-2 | Dry Cave | the Misty Mountains | 3 | portal | miniature (rooms in one cell) |
| space:entrance-to-a-cave | Entrance to a Cave | the Misty Mountains | 3 | portal | miniature (rooms in one cell) |
| space:hidden-valley-2 | Hidden Valley | the Misty Mountains | 1 | portal | miniature (rooms in one cell) |
| space:troll-cave | Troll Cave | the Misty Mountains | 1 | portal | miniature (rooms in one cell) |
| space:cosy-smial | Cosy Smial | the Old East Road | 2 | portal | miniature (rooms in one cell) |
| space:a-tunnel-under-the-forest | A Tunnel under the Forest | the Old Forest Road | 1 | portal | miniature (rooms in one cell) |
| space:avenue-of-black-wild-willows | Avenue of Black, Wild Willows | the Old Forest Road | 2 | portal | miniature (rooms in one cell) |
| space:decomposed-cottage | Decomposed Cottage | the Old Forest Road | 1 | portal | miniature (rooms in one cell) |
| space:hidden-stream | Hidden Stream | the Old Forest Road | 1 | portal | miniature (rooms in one cell) |
| space:inside-a-tree | Inside a Tree | the Old Forest Road | 1 | portal | miniature (rooms in one cell) |
| space:secluded-animal-trail | Secluded Animal Trail | the Old Forest Road | 1 | portal | miniature (rooms in one cell) |
| space:a-dank-grotto | A Dank Grotto | the Redhorn Pass | 3 | portal | miniature (rooms in one cell) |
| space:the-east-gate-of-moria | The East Gate of Moria | the Redhorn Pass | 2 | miniature | portal (no cell holds its rooms) |
| space:a-space-in-fornost-1 | Ruined King's Road | the Road to Fornost | 52 | miniature | portal (too many rooms for a cell) |
| space:base-of-a-decaying-tower | Base of a Decaying Tower | the Road to Fornost | 2 | miniature | portal (no cell holds its rooms) |
| space:a-mill-yard | A Mill Yard | the Shire | 4 | miniature | portal (too many rooms for a cell) |
| space:bywater | Bywater | the Shire | 2 | miniature | portal (no cell holds its rooms) |
| space:white-square | White Square | the Shire | 4 | miniature | portal (too many rooms for a cell) |
| space:small-rocky-niche | Small Rocky Niche | the Tower Hills | 2 | portal | miniature (rooms in one cell) |
| space:a-gory-cave | A Gory Cave | the Trollshaws | 2 | portal | miniature (rooms in one cell) |
