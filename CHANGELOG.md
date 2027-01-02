# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2027-01-02 — Client Settings, lantern warmth and a calmer start

- New: Client Settings are now pages in the Settings side list (keys, mouse, slots, aliases, actions, gags and marks, variables, files), with more mouse buttons to bind, warnings when a binding overrides another, and help as you type commands.
- New: a lantern warmth setting in Graphics. The default keeps a little amber; Classic restores the old colour.
- Starting the game names what it is preparing, and more of that work happens in the background.

## 2027-01-02 — Action-bar slots, targeting and War window

- New: action-bar slots are edited in a popover where you play, with drag and drop across all 24, and a Slots & Quick page with editable quick actions.
- New: one blue selection across yourself, figures, objects, inventory and doors; red targeting also on room objects and doors; casting speed can be set per spell.
- Fixed: the War window no longer pulls you back to an old tab when its late reply arrives, and a second empty tab now loads by itself.

## 2027-01-02 — Windows memory, open doors, house eaves and fewer stutters

- Fixed: on Windows the game now notices when the PC runs low on memory and gives some back.
- Fixed: open doors in built walls now fold back flat against the wall instead of sticking out into the room.
- Fixed: house eaves no longer hang down over their doorways.
- Fixed: coming back to an area you left a little while ago no longer freezes the game for a moment.
- A still view costs the processor about 2 ms less in every frame.

## 2027-01-01 — Vulkan start, stutters, distant roofs, new bodies and small cave and map fixes

- Fixed: walking from room to room no longer risks a small stutter while the game works out which distant houses keep their roofs.
- Fixed: on slow computers, distant roofs and domes now appear within a few seconds instead of sometimes not at all.
- Fixed: roofs no longer vanish from houses whose walls you can still see, such as the glass dome in Rivendell.
- Fixed: loose flat pieces of ground no longer float in the rock around caves.
- Grinder and the young troll of the Troll Warrens now show their descriptions.
- Fixed: a fault in the ground's shader that could likely stop the game from starting with Vulkan on some Radeon cards.
- Added: the young troll, Thurn, Harry Goatleaf and the lamp-lighter of Bree each have a body of their own.
- Added: Eldinor, the steward of the Valar and the old innkeeper have bodies of their own.

## 2027-01-01 — Fixed: the guardroom beside the pontoon bridge now floats at its door.

## 2027-01-01 — Streets and woods between the rooms are dressed again without errors.

## 2027-01-01 — Fixed: no thin strip of flat ground at the foot of a cave wall beside a built room.

## 2027-01-01 — Fixed: cave walls over some low openings no longer fold over themselves.

## 2027-01-01 — Fixed: Stalactites hang over cave lakes and flooded tunnels where the room describes them.

## 2027-01-01 — Fixed: a cave's way down a rock face opens at the top of the face instead of running on into a cap of rock.

## 2027-01-01 — Fixed: things such as ladders, rubble and fence runs no longer stand inside the hedges, rocks and fences at a room's edge.

## 2027-01-01 — Fixed: the guardroom beside the pontoon bridge now floats at its door.

## 2027-01-01 — Fixed: houses above falling ground stand on a stone footing instead of hanging in the air.

## 2027-01-01 — Fixed: a hewn wall panel no longer stands before a cave's own rock beside a deep shaft.

## 2027-01-01 — Fixed: angular rocks no longer have small wrongly shaded faces.

## 2027-01-01 — Fixed: after a walk that ends just past a corner the camera and controls follow the way you last walked.

## 2027-01-01 — One long house in Tharbad has a roof over its whole width.

## 2027-01-01 — The corner of the stone bridge across the fissure below Weathertop has whole parapets, and nothing sticks out of its pier.

## 2027-01-01 — The Catacombs under Tharbad have walls of dressed stone.

## 2027-01-01 — The workshop wall of A Large Dwelling has logs above its stove.

## 2027-01-01 — A farmhouse and two small homes have their roofs.

## 2027-01-01 — Fixed: A building whose door the room outside describes openly is no longer missing until that door is found.

## 2027-01-01 — Fixed: in a cave beside a built hall you no longer see into nothing above the hall's side.

## 2027-01-01 — Fixed: furniture and ground clutter no longer stand where a field gate swings open.

## 2027-01-01 — Fixed: three wall pictures in caves now fade into the rock like the others.

## 2027-01-01 — The Gilded Suspension Bridges of Ost-in-Edhil hang from woven silver chains

## 2027-01-01 — Under the bridge across the fissure below Weathertop there is now a dark drop instead of a brown floor.

## 2027-01-01 — Fixed: from inside a cave, the forest outside its mouth can now be seen.

## 2027-01-01 — Fixed: the open leaves of a door in a standing rock no longer stick out in front of it.

## 2027-01-01 — none needed, a test only.

## 2027-01-01 — Fixed: Steep faces of land are no longer drawn pure black in Natural terrain lighting.

## 2027-01-01 — Fixed: the land outside a cave mouth in the mountains is now rock, not meadow.

## 2027-01-01 — Fixed: a gate in a fence, hedge or low wall now opens away from your character.

## 2027-01-01 — The Necromancer’s rooms are closer together and a taller vault clears the royal passages. The garrison route joins up around the sealed cache and Celepharn’s hall has one continuous ceiling.

## 2027-01-01 — Soil and stone patches on stream banks have the colour of the ground beside them.

## 2027-01-01 — The game's scripts load again after the rule that keeps people out of a beach's water.

## 2027-01-01 — Fixed: a hidden way into a hillside, once found, has the ground colours of any other such way.

## 2027-01-01 — A weathered timber arch now crosses the fissure below the Black Tower on the road to Fornost. A vine-covered stone wall encloses the yard.

## 2027-01-01 — A leaning black watchtower with a twisted parapet, carved stone door and thorn growth now guards the badland on the road to Fornost.

## 2027-01-01 — See through the Grey Mountains lookout in all four directions and find the scarred sentry room below.

## 2027-01-01 — Fixed: Hidden ways in the hills no longer show in the land before you have found them.

## 2027-01-01 — A house side in its shut state is one complete plain wall.

## 2027-01-01 — Swimmers can follow submerged cave passages without a staircase appearing in the water.

## 2027-01-01 — Fixed: a house door no longer vanishes once you have learnt what house is behind it.

## 2027-01-01 — In the houses wider than one room square, people no longer stand in or beyond the walls.

## 2027-01-01 — Fixed: A dark panel no longer stands across stair doorways in dug passages.

## 2027-01-01 — Fixed: A tower door that the room outside it describes is no longer hidden behind the tower's wall.

## 2027-01-01 — The battlemented wall pieces are gone from more open streets, farmyards and courtyards, in Bree, Hobbiton, Stock, Dwaling and Rivendell too.

## 2027-01-01 — The bridge across the fissure under Weathertop turns in the middle, from its north side to its east side.

## 2027-01-01 — Fixed: Ground in a river's valley is no longer raised to hold the water.

## 2027-01-01 — Fixed: a passage in a cave opens from whichever of its rooms you find it in.

## 2027-01-01 — Fixed: Rivers no longer stand above the ground of the rooms beside them.

## 2027-01-01 — Stream banks in towns curve softly and match the ground beside them.

## 2027-01-01 — Changed: the Entrance to the Mines in the Blue Mountains is a high hewn cavern, with a fence round its shaft, a hoisting platform and stacked ore buckets.

## 2027-01-01 — The banks of a stream run on under a low bridge, without brown rectangles beside it.

## 2027-01-01 — The lawn round the silver basin in the golden wood no longer has smeared lumps of earth on it.

## 2027-01-01 — Loose pieces of battlemented town wall no longer stand in the streets of Fornost, Bree, Tharbad, Rivendell and the Grey Havens: a hedge, a fence, a low wall or open ground is there instead.

## 2027-01-01 — Fixed: fewer rivers and streams run uphill, and fewer banks are left under their water.

## 2027-01-01 — Fixed: a stair behind a door in a cave is drawn as steps again, not as a ladder.

## 2027-01-01 — Changed: the Rohir smith works beneath a hanging hide beside a two-sided stove, and the farmer’s rest house has round windows facing the fields.

## 2027-01-01 — Changed: A Farmer’s Hut in the Vale and the Old Captain’s Home in the Shire have matching walls and roofs inside and out.

## 2027-01-01 — Fixed: a way not yet found through a town wall or palisade no longer shows as a gap in it.

## 2027-01-01 — Changed: the stair of the Cosy Smial at Archet stands in its back corner, with a carved guard round it.

## 2027-01-01 — In the wooden hut wider than one room square, the bed no longer stands in front of the window.

## 2027-01-01 — In the houses wider than one room square, furniture keeps clear of the walls and the doorway by its true place.

## 2027-01-01 — Fixed: the Thirsty Ranger's Inn in Tharbad stands under its own plank roof

## 2027-01-01 — A door hidden from one side only now shows its own metal or timber leaf once found.

## 2027-01-01 — Tharbad sewers: stonework, ceilings and iron brackets closer to the room texts

## 2027-01-01 — Gardens and parks of the Grey Havens and Rivendell are closed by low fences and railings, no longer by bushes alone.

## 2027-01-01 — On a beach people, shopkeepers, arrivals and signs keep to the dry sand.

## 2027-01-01 — The water in the Watery Chute under Tharbad runs, winding down faster and faster

## 2027-01-01 — Hidden doors described as iron, bronze or silver look like metal doors once found.

## 2027-01-01 — No ditch runs from a sunken pond across the level land around it.

## 2027-01-01 — Where a room is tight, a way down described as a slope is now drawn as a slope instead of a hole.

## 2027-01-01 — Changed: the stair of the Cosy Smial at Archet is a carved wooden one.

## 2027-01-01 — A road that crosses a gorge now dips a little between its cliffs instead of dropping to the gorge's floor.

## 2027-01-01 — Hidden doors described as metal or stone no longer turn to wood once found.

## 2027-01-01 — The white bench under the Ancient Trees and a pine in Rivendell's small park stand clear of the ways.

## 2027-01-01 — Ponds in towns and woods have a rounded waterline.

## 2027-01-01 — The small cove at the Grey Havens has a curved sandy beach.

## 2027-01-01 — In Fornost the washing crosses the street, the oil pot tips over its holes, and the floor pictures stand upright for those who walk in.

## 2027-01-01 — The pool, mosaic, coats-of-arms, floor holes and oil pot of Fornost are named rightly under the mouse.

## 2027-01-01 — The arms of the Eketta and Hyarrs families in Fornost bear a sword under stars and a sea-bird over waves.

## 2027-01-01 — In the houses wider than one room square, furniture keeps clear of the walls and the doorway by its true place.

## 2027-01-01 — Changed: the Cosy Smial at Archet has round windows on the village and hobbit furniture, and its cellar is full of wine casks.

## 2027-01-01 — The thermal baths of Fornost have a stone basin of clear, yellowish spring water, under a roof.

## 2027-01-01 — Fixed: a stove or hearth in the houses of the open land stands under its chimney, and the stovepipe reaches it.

## 2027-01-01 — Through the barred holes over the gate of Fornost the torchlit passage below can be seen.

## 2027-01-01 — Over the gate of Fornost an iron pot of oil tips on its axis, worked by a winch.

## 2027-01-01 — Changed: the hay storage is filled with seven heaps of loose hay of different sizes.

## 2027-01-01 — Changed: the hunters' hut on the downs has two bedrolls and a table, and no hearth.

## 2027-01-01 — Fixed: a stove or hearth in the houses of the open land stands under its chimney, and the stovepipe reaches it.

## 2027-01-01 — A bridge beside falling land no longer stops the bake of its water.

## 2027-01-01 — Rows of washing flap on ropes over Short Street in Fornost.

## 2027-01-01 — Ponds, coves and swamps in towns and woods have a shore of their own instead of square edges.

## 2027-01-01 — A wooden door its room calls carved now has a carved oak leaf, as south of 3773

## 2027-01-01 — The arms of Fornost's seven houses are weathered stone inlays in the pavement of Arnor Lane.

## 2027-01-01 — The floor of Fornost's thermal baths shows Ulmo in a worn stone mosaic from wall to wall.

## 2027-01-01 — On a tower top you can walk right up to the parapet.

## 2027-01-01 — The top of a tower no longer flickers round its hatch.

## 2027-01-01 — Tharbad sewers: water swirls down the chute, and the two collapsed tunnel ends are closed from floor to roof

## 2027-01-01 — Fixed: a way not yet found through a town wall or palisade no longer shows as a gap in it.

## 2027-01-01 — Changed: the old barn in the Ettenmoors holds old hay, a barrel and cobwebs.

## 2027-01-01 — Changed: the Beorning farmer's humble home is a low log house with a roof, one stove and a chimney.

## 2027-01-01 — Changed: the pigsty has two rows of fenced boxes, each with its trough.

## 2027-01-01 — A hidden door covered in runes stays stone after you find it.

## 2027-01-01 — Fornost's Market Square and Arnor Lane no longer have a stretch of city wall standing in the middle.

## 2027-01-01 — A door hidden from one side is a plank door once you have found it, and from its open side it has boards, straps and an oak frame.

## 2027-01-01 — A door in a town's portal fills its opening, and a found hidden door with a black plank leaf counts as wood.

## 2027-01-01 — the oxcarts of Fornost's Market Square stand in its corners, clear of the inn's door

## 2027-01-01 — carts and other large things no longer stand squarely before a doorway

## 2027-01-01 — A tent wall between two rooms of different height is no longer drawn twice in the same place.

## 2027-01-01 — Wall posts at the corners of some rooms no longer hang in the air.

## 2027-01-01 — Changed: the dirty cabin has a bed, a table, a barrel and wood by the fireplace.

## 2027-01-01 — Changed: the old mountain hut has a bed of hay, a bench and a cobweb.

## 2027-01-01 — Changed: the hay storage holds three heaps of loose hay instead of many haystacks.

## 2027-01-01 — Changed: the bed in the hideaway in Dunland is low hay instead of a haystack.

## 2027-01-01 — Changed: the hunters' hut on the downs has a hearth, two bedrolls and a table.

## 2027-01-01 — Changed: the farmer's hut at the Midgewaters has a hearth, two beds, a table and a shelf.

## 2027-01-01 — Changed: the small hut in the Lhûn valley has a hearth, beds, a table, a shelf and a chest.

## 2027-01-01 — The Catacombs under Tharbad have a roof, the Tube is a round rusted pipe, and the rope bridge crosses a chasm.

## 2027-01-01 — Changed: the small hut in the Lhûn valley is one log house inside and out, with windows.

## 2027-01-01 — Homes that stand on the street line in Fornost show one wall and one door, their own.

## 2027-01-01 — Fixed: the roofs of joined elven houses follow the rooms below them.

## 2027-01-01 — Rivendell's gardens of flowers have balustrades and field walls, and hedges stand only where growth is named.

## 2027-01-01 — Tharbad: a house wall stands behind the back doors of Chapman's Lane.

## 2027-01-01 — Tharbad: the houses at Main Street and The Black Moon Street close their side without gaps at the ends.

## 2027-01-01 — The slope above the old mine in the Blue Mountains has low boulders at its edge, so the view over the valley is free.

## 2027-01-01 — The slope above the mine entrance in the Blue Mountains has bushes instead of a timbered house.

## 2027-01-01 — Fornost's gardens have fences and hedges, and its two terraces have railings.

## 2027-01-01 — Tharbad: the painted house on Main Street is a burned-out ruin on the side of The Black Moon Street.

## 2027-01-01 — More sides of the Grey Havens end at a low railing, a hedge or a fence instead of a house front with no house behind it.

## 2027-01-01 — Tharbad: the city wall now runs behind the houses at A Small Dark Path and Main Street.

## 2027-01-01 — Rivendell's gardens have hedges and its look-outs balustrades instead of loose house walls, and its wooden houses have timber fronts.
