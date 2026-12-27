# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-27 — People in outdoor rooms now really stand on the measured ground, off ledges and steep rock.

## 2026-12-27 — Crowd placement reuses doorway positions and the room transform while checking floor spots.

## 2026-12-27 — Houses whose walls have windows of their own no longer show square shuttered ones drawn over them outside.

## 2026-12-27 — Empty rooms avoid repeated ground-container refreshes and unnecessary placement work.

## 2026-12-27 — Reuse preloaded recordings when choosing and starting sounds during play.

## 2026-12-27 — At a way out of a cave or mine into open land you see the sky and plain outside, at the hour and in the weather, and rain or snow falls only out there.

## 2026-12-27 — The ground below the starting height keeps its full detail, roads, light and weather.

## 2026-12-27 — After an update the game recompiles only the shaders that changed.

## 2026-12-27 — No more freezes in play from the shader cache being written out; it is saved when you quit.

## 2026-12-27 — Keys and mouse buttons bound for play do nothing on the login screen: I no longer opens the inventory there.

## 2026-12-27 — Closing the game shows a line with a bar and what it is doing, and ends without first taking the drawn world apart.

## 2026-12-27 — Lava in Moria lies level instead of climbing the stairs, and ruins whose roof is gone no longer show a ceiling.

## 2026-12-27 — Inside a ruin whose roof is gone you now see the sky, not a whole plank ceiling.

## 2026-12-27 — The lava in Moria's pools lies level: it no longer climbs the stairs and banks of its room.

## 2026-12-27 — Tutorial hints in the Log view are styled and clickable, and contextual Quick Action buttons appear during the Gandalf tutorial and Halls of Mandos.

## 2026-12-27 — The room list does less work on repeated creature sightings.

## 2026-12-27 — The room list prepares target names together in crowded rooms.

## 2026-12-27 — The target bar reuses the active key layout when updating its hints.

## 2026-12-27 — Interactive character creation wizard with live MUME output/input pane, automatic roster refresh, accented name and Unicode config-slug support, and subrace forwarding into first-login setup.

## 2026-12-27 — The soft grounds behind the HUD corners are shaded again only where something changed, not all of them at every step.

## 2026-12-27 — Adaptive terrain prepares nearby cliffs on a worker while walking.

## 2026-12-27 — The minimap no longer checks every entrance of the world each time it is drawn.

## 2026-12-27 — The minimap no longer goes through every name and mark of the world at each step.

## 2026-12-27 — Stepping into a room with things on the ground no longer reads the whole item table again (35 to 54 ms a step).

## 2026-12-27 — Updated the remaining three guide slides to use the wizard mascot instead of the old hobbit mascot.

## 2026-12-27 — Walking into a room with people in it no longer freezes the game for a second or more, as it did in the Blue Mountains halls.

## 2026-12-27 — Torches and wall pictures in low caves hang under the ceiling instead of inside the rock.

## 2026-12-27 — Torches and chains in big caves hang on the rock wall instead of inside it.

## 2026-12-27 — Climbs in narrow caves stand free on the floor where no rock wall is close enough to lean on.

## 2026-12-27 — The Orkish Outpost's north gate now hangs in its palisade instead of standing in a hole twice its width.

## 2026-12-27 — Cave walls are drawn as lit rock again, not black.

## 2026-12-27 — Some hidden holes and ladders in caves no longer give themselves away by a bulge in the rock.

## 2026-12-27 — Beorn's farmstead stands at its gate, not half a room beside it.

## 2026-12-27 — The roof round a hole in a cave no longer has a sliver folded onto itself.

## 2026-12-27 — From outside, a cave's roof no longer sticks out of the hill like a lid, and cave walls no longer fold into themselves.

## 2026-12-27 — A cramped hall in a cave is a small room again instead of a tunnel.

## 2026-12-27 — Cave rock no longer smears sideways or speckles black by lantern light.

## 2026-12-27 — The burnt outpost climbs between cliffs, as its rooms describe.

## 2026-12-27 — The big orc camp has its palisade, and its barracks halls are as large as they are described.

## 2026-12-27 — The small ledge in the orc fort is now wide enough to stand on.

## 2026-12-27 — Doors and gates in narrow or wide rooms now fill their openings instead of being squeezed or stretched.

## 2026-12-27 — A rock door you have found in a hillside now stands in the rock face you look at, not across the grass in front of it.

## 2026-12-27 — Cave rock no longer smears sideways or speckles black by lantern light.

## 2026-12-27 — The roofs of the orc throne hall, the concealed fort and two dens are as high as their descriptions say.

## 2026-12-27 — The rooms of smelly chamber are drawn as large as their descriptions say.

## 2026-12-27 — The rooms of escape passage are drawn as large as their descriptions say.

## 2026-12-27 — The rooms of entering a damp chamber are drawn as large as their descriptions say.

## 2026-12-27 — The rooms of dirty cave are drawn as large as their descriptions say.

## 2026-12-27 — The rooms of a wolf den are drawn as large as their descriptions say.

## 2026-12-27 — The rooms of dilapidated hut are drawn as large as their descriptions say.

## 2026-12-27 — The great hall and the ruined hall of the keep in the savage garden are drawn larger.

## 2026-12-27 — A wall beside a floor built high overhead stands on its own floor again instead of hanging in the air.

## 2026-12-27 — The rooms of concealed fort in the rock are drawn as large as their descriptions say.

## 2026-12-27 — The rooms of durbuk hai refuge are drawn as large as their descriptions say.

## 2026-12-27 — A room on a river bank is no longer lowered below the water beside it.

## 2026-12-27 — The goblin chief's halls and the troll caves are drawn as large and as high as their descriptions say.

## 2026-12-27 — The orkish camp cave is as wide as described.

## 2026-12-27 — The orc barracks' alcove and smithy are as small as described.

## 2026-12-27 — The orc camp's approach trail lies where its ways lead, and its halls, huts and alleys are sized as described.

## 2026-12-27 — The rooms of the two orkish outposts are as large or small as their descriptions say.

## 2026-12-27 — Orc huts, camps and holds are built of timber or cut rock instead of Men's stone, the orc outpost has its palisade ring, and an archway stands only where a room's description names one

## 2026-12-27 — Webs lie on the rock and keep the ways clear.

## 2026-12-27 — Gates into towns and camps now have their doors when seen from inside.

## 2026-12-27 — Low cave passages meet high rooms under a proper rock wall in more places, instead of a roof that sinks down.

## 2026-12-27 — Orc caves outside Moria take the size and height their descriptions give: great halls are great, tunnels are narrow

## 2026-12-27 — Tharbad no longer has a high bank of earth under its roofs.

## 2026-12-27 — A plain doorway or opening no longer gets an arch frame the room never mentions.

## 2026-12-27 — Balconies, roof terraces and tower tops that stand over other rooms are no longer walled in by boulders and thicket.

## 2026-12-27 — One goblin cave no longer gets a high roof its description does not mention.

## 2026-12-27 — Underground lakes and streams are bare rock, not dressed halls, unless the room speaks of built work.

## 2026-12-27 — Underground lakes, kennels, cells, cellars and tombs are open rooms instead of tunnels.

## 2026-12-27 — Furniture in the resized goblin rooms stands inside the walls again.

## 2026-12-27 — The goblin goblin town has new room sizes and roofs.

## 2026-12-27 — The goblin mines has new room sizes and roofs.

## 2026-12-27 — The goblin escape passage has new room sizes and roofs.

## 2026-12-27 — The goblin outpost under the hills has new room sizes and roofs.

## 2026-12-27 — The goblin beneath an overhang has new room sizes and roofs.

## 2026-12-27 — The goblin gaping mountain chamber has new room sizes and roofs.

## 2026-12-27 — Cave passages with a hole or stairs keep their own width

## 2026-12-27 — The goblin roughly-hewn-tunnel has new room sizes and roofs.

## 2026-12-27 — The goblin natural-cavern has new room sizes and roofs.

## 2026-12-27 — The goblin inner caves now have a larger main cavern and smaller, tighter side caves.

## 2026-12-27 — The flooded escape tunnel's passages and chambers are now as low and tight as described.

## 2026-12-27 — In the Zaugurz outpost the crawlways and narrow tunnels are now small, the underground stream longer and the gathering hall higher.

## 2026-12-27 — The shaman's chamber is now round and smooth, the slave pen and ritual hall are wider, and the grey tunnel is rock.

## 2026-12-27 — An orc outpost that speaks of its palisade now has one round it.

## 2026-12-27 — The hall of arms, armoury and eating hall are larger and higher, the chieftain's quarters wider, and the corridors narrower.

## 2026-12-27 — The collapsed cavern behind the demolished gate now has a higher roof, and its side tunnels are sized as described.

## 2026-12-27 — Some walls no longer show a doorway before you have found what is behind it.

## 2026-12-27 — Narrow tunnels and crawlspaces in caves are narrow

## 2026-12-27 — The great orc cavern at the well is now one domed hall with a smoke hole, and its tunnels and pits are sized as described.

## 2026-12-27 — In the old orc caves the High Cavehall is now one tall vault, and cells, tunnels and niches are as small as described.

## 2026-12-27 — The hollow at the mine entrance is a high natural cave again, with the shaft and storeroom drawn small.

## 2026-12-27 — The Nether Route under Emyn-nu-Fuin has caves, crawlspaces and halls of the sizes its descriptions say.

## 2026-12-27 — Rooms whose description says stone walls keep them when the rooms around them are wooden, such as the orcs' Stone Guard House.

## 2026-12-27 — The rooms of the orc camps that said nothing of their makers are now the orcs'.

## 2026-12-27 — The orc caves under Emyn-nu-Fuin are now as large and high as their descriptions say.

## 2026-12-27 — Orc camps and huts no longer wear the walls of Men: timber above ground, cut rock below.

## 2026-12-27 — A flat band no longer shows above doorways seen from a cave.

## 2026-12-27 — Moria's Black Chasm, Royal Way and militia rooms show what the orcs left there: chains, skull niches, pallets, bones and defaced carvings.

## 2026-12-27 — An upstairs room in a small house has its walls again.

## 2026-12-27 — In Moria, the Uruk caves, barracks and militia rooms now hold their chains, pallets, skulls, bones, refuse and orc scratchings.

## 2026-12-27 — In rooms larger or smaller than usual, others and markers now stop at a house's front.

## 2026-12-27 — Moria's Burzruth and Uruk-Moragog rooms, outpost and kitchen now show what their descriptions name, in orc furnishings.

## 2026-12-27 — Skulls, giant bones and trophies stand along the cliffs of the burnt orc outpost.

## 2026-12-27 — Moria's orc guard rooms and stores now have sleeping mats, pallets, crude stools, heaped equipment and bones, and the Red Eye looks down from the guard-post's north wall.

## 2026-12-27 — Cave ways no longer end in bare rock where a house stands far above or below them.

## 2026-12-27 — Moria's Durghash orcs have the Red Eye behind their throne, over their battle pit and in their caves.

## 2026-12-27 — Orc outposts, holds, dens and the troll caves are furnished as their descriptions say; orc forges, anvils, an alarm bell and torture racks.

## 2026-12-27 — Three orc outposts have their garbage piles, trophies, racks, carcasses and skulls on poles.

## 2026-12-27 — The troll caves show the goblins' barracks, kitchen and lodge and the trolls' homes and hoards.

## 2026-12-27 — A ruined keep, a hidden fort and small caves held by orcs show who lives there.

## 2026-12-27 — Goblin-town and the Zaugurz outpost get an orc forge, an anvil, an alarm bell and a torture rack.

## 2026-12-27 — Small orc holds have their bunks, cages, fires, racks and prison chains.

## 2026-12-27 — Small orc holds have their bunks, cages, fires, racks and prison chains.

## 2026-12-27 — Figures and markers stop before a few more houses instead of going into them.

## 2026-12-27 — Fallen trunks and other large fallen things now lie beside paths and walking lines, not across them.

## 2026-12-27 — Underground doorways that lead somewhere far off now show dark rock behind them, and no earth shows in thin lines at their edges.

## 2026-12-27 — Every kind of web a cave describes is hung where the rock can hold it.

## 2026-12-27 — Log posts and timber frames in the orc caves reach the roof they hold up.

## 2026-12-27 — The bake reuses initial room heights when only the floor shifts change between passes.

## 2026-12-27 — Speed up edge baking when several land answers give the same result.

## 2026-12-27 — People in outdoor rooms stand on the real ground and keep off ledges and deep water.

## 2026-12-27 — Cobwebs and cocoons in caves hang flat on the rock again at a size you can see.

## 2026-12-27 — No more earth slivers beside house walls and doorways on sloping ground.

## 2026-12-27 — Cold and broken fires and lamps no longer stand with painted flames.

## 2026-12-27 — No more brown wedges stand in the gaps beside town houses.

## 2026-12-27 — Camp fires standing in the world burn again, while empty fire pits and rings of stones stay cold.

## 2026-12-27 — The guard tower by the Nan Duin and its stables stand just above the river instead of below it.

## 2026-12-27 — The guard tower by the Nan Duin and its stables stand just above the river instead of below it.

## 2026-12-27 — Natural rock bridges are the colour of the rock around them.

## 2026-12-27 — A cave passage that leads on out of sight now runs into the dark instead of ending in a wall of rock.

## 2026-12-27 — Seen from a cave, the wall piece above a doorway into a built hall is rock again, not smooth pale stone.

## 2026-12-27 — Camp fires that nothing speaks of as burning are now cold.

## 2026-12-27 — The ground along house walls and rock now slopes cleanly instead of showing brown wedges.

## 2026-12-27 — A village stands centred on the way that leads into it.

## 2026-12-27 — Doorways from stone halls down into lower caverns are open again instead of filled with rock.

## 2026-12-27 — The lamp of a house now hangs over its door.

## 2026-12-27 — Doorways from stone halls down into lower caverns are open again instead of filled with rock.

## 2026-12-27 — Fallen trees the words put on a stream's banks now lie there, on dry ground.

## 2026-12-27 — Doorways from stone halls down into lower caverns are open again instead of filled with rock.

## 2026-12-27 — Natural rock bridges are the land's own rock.

## 2026-12-27 — The natural rock arch over the Bruinen and the natural bridge to nowhere are bare rock, no longer paved stone bridges.

## 2026-12-27 — Doorways from stone halls down into lower caverns are open again instead of filled with rock.

## 2026-12-27 — Natural rock bridges are the land's own rock, and their ends go into the banks instead of standing torn above them.

## 2026-12-27 — Doorways from stone halls down into lower caverns are open again instead of filled with rock.
