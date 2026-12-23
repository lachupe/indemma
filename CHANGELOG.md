# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-23 — #inspect shows what the client knows (#inspect state, #inspect errors), and scripts can read it and listen to it.

## 2026-12-23 — The stone arch that stood alone in front of Forlond, Harlond and Ost-in-Edhil is gone; the city's own gate shows.

## 2026-12-23 — Settings has a Developer page: one switch, Developer options, opens the map overlay, sky preview and tools there instead of in the game menu.

## 2026-12-23 — Switching the developer options off also ends a sky, weather or ground preview chosen on the Developer page.

## 2026-12-23 — Cave walls are cheaper to draw: moss, crust, crystal and the other coats are worked out only where they show, with the same pictures.

## 2026-12-23 — Cave walls where two kinds of stone meet are read the same way on every graphics chip, so no thin lines can show there; the grain of the stone shifts very slightly.

## 2026-12-23 — Water is cheaper to draw: waves are worked out only where they reach the picture, with the same look.

## 2026-12-23 — The inventory and shop windows never sell, drop, give or wield another thing of the same word after your inventory changed: such things wait until the list is read again, everything else works on.

## 2026-12-23 — With two waterskins, each Fill at a well fills its own.

## 2026-12-23 — No button acts on the wrong one of two things that share a word: they wait a moment while the window says it reads your inventory again, and a thing with a word of its own keeps working, in a fight too.

## 2026-12-23 — In a shop's Yours tab, Offer and Sell always act on the same item, and the Sell button names it with the keeper's price.

## 2026-12-23 — Editing a rule in Edit Line Fate never loses it: a failed save leaves the old rule working, and an edit keeps the rule's label, its on or off state, a mark's part and the file it stands in.

## 2026-12-23 — Reset bindings says whose keys go and which files it kept, and editing a switched-off reaction leaves it off.

## 2026-12-23 — An alias, key, list or button you change takes effect even when an included file has one of the same name.

## 2026-12-23 — A rules file cut short or locked by another program no longer costs you your rules; what stood before is kept as .bak.

## 2026-12-23 — #slot 13 to #slot 24 press the commands row, and switching an action off works when an included file holds it.

## 2026-12-23 — Changing many rules at once no longer holds the picture, and a rules file edited outside the game meanwhile keeps its lines.

## 2026-12-23 — Quick buttons saved for a place keep their number, change in the right file, and text from the game can no longer pass as an option of #quick or #unquick.

## 2026-12-23 — Sums with decimals, timers across sleep and rules on partial game data now do what the manual says.

## 2026-12-23 — Keys that open a window also work while the inventory or the character sheet is open.

## 2026-12-23 — Your own keys, aliases and actions are never replaced without a kept copy, and edits in a text editor survive the game's saves.

## 2026-12-23 — `#reaction` also moves or switches off the Combat and Group tabs' lines and the notices of creatures, scouting and the link; a Log line you move leaves the Log.

## 2026-12-23 — A slot can be an action's on/off switch (#slot 2 Idle=#action !idle), and an action can change what a slot holds while its key stays the same.

## 2026-12-23 — Every window has a name: `#window NAME` opens or closes it, `#window NAME on` or `off` does one of the two, `#window` alone lists them, and Tab completes the name.

## 2026-12-23 — `#reaction` moves, silences or switches off what the client shows and sounds by itself, group calls too, and a right click on a Log line sets its level.

## 2026-12-23 — Your rules can now decide, count and wait: #if and #else, #var n=($n + 1), and the timers #in and #at.

## 2026-12-23 — Your first character is asked how to set up keys and aliases, a click on a profile changes its starter, and Client Settings shows which file each line comes from.

## 2026-12-23 — Save a quick button for a room, a mob or an item with #quick -room, -mob or -item; it shows only there, and a few rooms with levers and chains have one as shipped.

## 2026-12-23 — New #event rules run your commands when your target or room changes, the link drops or MUME sends a package (#help events lists the names).

## 2026-12-23 — #loadmap FOLDER plays another map folder again; #gd says why it stopped when it has no value

## 2026-12-23 — A landing package that finds no Godot slot or memory says so instead of "tests failed", keeps every branch and its bake, and holds the landing queue until there is room.

## 2026-12-23 — The room card names a missing thing that stands on the same side as a drawn one, and its Drawn and Missing lines follow the world as it is baked now.

## 2026-12-23 — Every shader the game draws, houses included, is compiled before you enter, a first start compiles only the terrain lighting you chose, and a release fails its check when one of our shaders is not precompiled.

## 2026-12-23 — Fewer stutters the first time a portrait is drawn, and on Mobile the first time glow, a lower render scale or a reflecting water appears.

## 2026-12-23 — A first start compiles only the outdoor land it draws, and the first change of water, atmosphere or terrain lighting after a start now waits for its shaders

## 2026-12-23 — A first start compiles only the outdoor land it draws, not both (about 12 s less compile work on a cold start)

## 2026-12-23 — The first start no longer compiles our own shaders: the release now bakes every one of them for Forward+ and Mobile.

## 2026-12-23 — Hidden, your character is a little see-through; others who sneak in or out walk crouched and faded.

## 2026-12-23 — Hidden, your character is a little see-through; others who sneak in or out walk crouched and faded.

## 2026-12-23 — Hidden, your character is a little see-through; others who sneak in or out walk crouched and faded.

## 2026-12-23 — Hidden, your character is a little see-through; others who sneak in or out walk crouched and faded.

## 2026-12-23 — Hidden, your character is a little see-through; others who sneak in or out walk crouched and faded.

## 2026-12-22 — Bash, backstab, sneak, hide, search and the other delayed skills have their own poses and sounds, begun and ended by the game's lines: a backstab circles behind its victim, corrupt and create focus play in stages. No cast ring for skills.

## 2026-12-22 — With the developer options on, a session on the same computer can look into the running game and act in it. A sign and a line in the terminal show it; with the options off nothing is recorded and nobody can attach.

## 2026-12-22 — The key hints also appear at a low frame rate in a fight, while effects count their seconds.

## 2026-12-22 — Holding Alt lays the key hints out over a few frames instead of in one, and a slot's hint no longer repeats the key its corner shows.

## 2026-12-22 — Key hints on Alt no longer overlap or cover other text, and the icons at the lower right show their name and current key.

## 2026-12-22 — The board's ticket summary shows Performance tickets again beside Bake.

## 2026-12-22 — On clear days the daylight is brighter: a stronger sun and a slightly stronger fill in the Enhanced atmosphere. Night, dusk, rain and snow stay as they were, and the light eases when you step under a roof or into a cave.

## 2026-12-22 — The leftover second copy of the model usage adder is deleted.

## 2026-12-22 — The item stats importer no longer sends an email address to the wiki.

## 2026-12-22 — A creature of a kind not seen before no longer stops the game for a moment while its body is made ready.

## 2026-12-22 — Checks before landing now stop new code that would compile a shader during play: base materials, global render features and shader files outside src/ must go through their owners.

## 2026-12-22 — A ticket with work in both the game and the shared C++ libraries closes only once the game's part has landed and been reviewed.

## 2026-12-22 — Moving a thing from a bag straight to where you wear it no longer takes another thing of the same name when your inventory was cut short at the pager.

## 2026-12-22 — A shop no longer waits for ever for what you carry when that list was cut short at the pager.

## 2026-12-22 — Tickets for the shared C++ libraries can close on those libraries' own tests, and the ticket tools find a player request's stored camera however they are started.

## 2026-12-22 — Leaving MUME's pager in the middle of a listing no longer empties your equipment, inventory or effects.

## 2026-12-22 — A new material made outside the material library, a screen-wide graphics feature switched outside its owners, or a shader outside the game's shader folders now fails the contract check, naming the file and line, so none can compile in play unnoticed.

## 2026-12-22 — A group tell floats over the world once instead of twice.

## 2026-12-22 — The light you carry is stronger in caves.

## 2026-12-22 — Warning and shop signs are medieval wooden boards; the modern diamond signs are gone.

## 2026-12-22 — An opened boulder door rolls clear of the way instead of staying in front of it.

## 2026-12-22 — The ground takes a third of the inventory window, and a divider you move stays where you put it.

## 2026-12-22 — The room details show "Drawn here" only when the Developer menu is on.

## 2026-12-22 — A group tell from another player shows once in Communications and sounds once, and a call said in it is shown.

## 2026-12-22 — A group tell no longer changes whom the reply key answers, and it plays only the group tell's sound.

## 2026-12-22 — A short or repeated group tell right after another one no longer goes missing from Communications.

## 2026-12-22 — The Group tab calls your own entry "you" instead of "someone (you)".

## 2026-12-22 — In high view the mouse wheel now always sets the running height while you run, closer than the standing zoom too, Reset view clears it, and one late step no longer throws the camera in.

## 2026-12-22 — The notes under the mouse settings now say what each one does when ticked, inverted look included.

## 2026-12-22 — Turning the mouse wheel while running in the high view now sets how far out the camera goes on the move and leaves the zoom at rest alone, and the camera no longer swings in and out on a slow walk.

## 2026-12-22 — Trees, bushes and ground cover that shrink as you zoom out are now drawn with less detail to match their size, so wide views cost the graphics card less.

## 2026-12-22 — Thickets along the edges of rooms now have the same muted greens as the bushes inside them.

## 2026-12-22 — Bushes, hedges and grass tufts now have the same muted greens as the trees around them, instead of bright lime.

## 2026-12-22 — Log in no longer stays locked when the game reads its models on demand

## 2026-12-22 — A landing no longer applies map edits a second time when their branch already carries the result.

## 2026-12-22 — Map edits from about 90 requests: Barrow-downs, troll and goblin caves, Mirkwood, Rivendell's heights, Tharbad's surroundings, the Greenway hills and many single rooms.

## 2026-12-22 — Swimming under Tharbad's stone bridge or the boardwalk you see yourself through the deck again.

## 2026-12-22 — The crack in the ravine west of Fast Flowing River is drawn as an open cave mouth.

## 2026-12-22 — The Barrow-downs lie where their ways lead, north-west beside the forest.

## 2026-12-22 — Hedges, fences and rocks named at the edge of a drop now stand there; stacked rooms, ways at a chapel hill, cave passages and low pier ladders sit at their right height; berries grow on their plants; wooden pillars under rock are timber frames; halls have no cart ruts over flagstones.

## 2026-12-22 — Pillars, torches and tables no longer take their places from what the words say of another thing in the same sentence.

## 2026-12-22 — More of the spiders' web tunnels over the Old Forest Road keep out the sun and the rain, as the game says.

## 2026-12-22 — The spiders' web tunnels high in Mirkwood's trees are closed tubes of web again, not rooms with house walls.

## 2026-12-22 — Fighters no longer stand in a stairwell, and the last attacker closes in when the others fall.

## 2026-12-22 — A way up or down between two rooms is the same kind of way seen from either room.

## 2026-12-22 — Trees that stand in brush are as small as the layout editor set them, about half as high as before.

## 2026-12-22 — Wooden supports in tunnels and mines are timber frames instead of stone columns, and pillars no longer stand inside cave walls.

## 2026-12-22 — Timber towers no longer show a black square at each corner between their floors

## 2026-12-22 — Wild berries, orchard fruit and field crops no longer stand as a grocer's crates; the bush, tree, vine or crop they grow on is drawn.

## 2026-12-22 — A door or boulder at a small cave entrance now fits the hole instead of towering over the rock.

## 2026-12-22 — Inside a cottage or a ruin the far walls and the floor now stay solid, and only what hides you opens.

## 2026-12-22 — The log site has an open shed, and Dunland's huts, halls and stables are built the Dunlending way

## 2026-12-22 — Ruins are broken open where you walk in, with moss and rubble, and some keep part of their roof

## 2026-12-22 — Shacks and tumbledown huts look it: leaning walls, sagging patched roofs, props

## 2026-12-22 — Houses of kit parts stand in earth and grass, and their doors open without cutting into the frame

## 2026-12-22 — Pot-holes in a road and well-worn floors are no longer drawn as a hole up or down.

## 2026-12-22 — Graphics has a new row, Anti-aliasing: Auto, Off, FXAA or SMAA. Auto smooths edges with SMAA on Forward+ and with FXAA on Mobile. Skies and dark walls show fewer colour bands.

## 2026-12-22 — The garden of a hobbit hole near Scary is whole again: its ways and hedges now stand where the garden stands.

## 2026-12-22 — Pillars, torches and tables no longer take their places from what the words say of another thing in the same sentence.

## 2026-12-22 — Hobbit houses inside villages and other places no longer stand on a square patch of odd turf.

## 2026-12-22 — House foundations look like field stone instead of black rubble, and shingle roofs no longer show a repeating pattern

## 2026-12-22 — The ground before a house's door can be walked: no bank or drop at the doorstep

## 2026-12-22 — The Rickety Residence no longer has a wall across its open side

## 2026-12-22 — No dark shard of ground comes through the tall fence beside Bree's Old East Road.

## 2026-12-22 — The houses beside Tharbad's streets stand in paved yards, without strips of bare grass.

## 2026-12-22 — Tharbad's stone bridge and boardwalk have real stone and weathered planks.

## 2026-12-22 — A room you move in the map editor now counts in every step of the next bake, so stairs, doors and walls are decided where the room stands.

## 2026-12-22 — Fence and bridge boards close together, without specks of light between them.

## 2026-12-22 — Opening the animation lab or another drawing tool no longer throws away the game's compiled shaders.

## 2026-12-22 — No kerb slabs lie across the street between Fornost's square and Craftsmen's Alley.

## 2026-12-22 — Trickling water outdoors no longer drips from the open sky, and every bake records what became of each hand-set way.

## 2026-12-22 — No pale band runs round Fornost's stone houses between the storeys.

## 2026-12-22 — Fornost's doorways have their lintels and the wall over them again, and no neighbour's window frame shows inside a room.

## 2026-12-22 — Shingle roofs no longer show rows of repeating dark blotches.

## 2026-12-22 — Houses that had a roof but no walls, or nothing at all, now stand whole, with a door on every side you can leave by; ruins stand open to the sky.

## 2026-12-22 — The stone houses of Fornost and Tharbad no longer show dark slits at their corners.

## 2026-12-22 — Bree seen from outside rises to its hill with the hobbit homes in it, and the road narrows into the town.

## 2026-12-22 — The hedge round the small Bree seen from outside is lower, so its houses and hill show over it.

## 2026-12-22 — The last two fence posts standing alone at the edge of Bree's dike are gone.

## 2026-12-22 — Thatched roofs in Bree and Fornost look like weathered straw, with a scalloped ridge held by hazel spars and a thick cut eave.

## 2026-12-22 — A test now fails when a bake step starts to use a field of a hand layer that it does not watch.

## 2026-12-22 — Bree's houses no longer run through each other where they meet at a corner.

## 2026-12-22 — The street-lamp before the Prancing Pony carries the inn's painted sign.

## 2026-12-22 — Seen from outside, Bree is now its real houses on a green hill, with the Prancing Pony, turf homes, hedge, gate and bridge

## 2026-12-22 — Bree's hedges no longer have rows of green mounds at their feet.

## 2026-12-22 — The east road into Bree crosses the dike on a wider bridge.

## 2026-12-22 — Bree's hedge outside stands on the town's side of its dike.

## 2026-12-22 — The banks of Bree's dike slope on under the bridge.

## 2026-12-22 — Bree's dike runs under the whole bridge and shows on both sides of it.

## 2026-12-22 — A changed cave ceiling, road floor or town edge now always reaches the world: a bake step that opens a hand layer without declaring it stops the bake.

## 2026-12-22 — Open archways, passages and ways into places now stand in the gap of their wall and on their path, no longer a few metres beside it.

## 2026-12-22 — Bree's upper storeys stand flush over the ground floor or step out over the street, and the Prancing Pony is white.

## 2026-12-22 — Houses have weathered plaster, real thatch, stone and timber, and the Prancing Pony has its sign.

## 2026-12-22 — The fence above the Prancing Pony on Stone Road follows the ground.

## 2026-12-22 — Sapo's Smial in Bree has its grass bank towards the garden again.

## 2026-12-22 — The bake's steps no longer lose time asking the system for large memory pages, and each step's log ends with its user and system seconds.

## 2026-12-22 — Built halls and cellars that border on a cave now really show their own walls on that side; the earlier entry said so, but the cave's rock was still drawn there.

## 2026-12-22 — Bree seen from outside shows its dike, with a bridge on the east road.

## 2026-12-22 — Bree has a deep dike round its hedge, and the bridge crosses it.

## 2026-12-22 — A fence guards the drop behind the Prancing Pony.

## 2026-12-22 — Map editor: mraise and sdraw group keep a room's full height on graded ground.

## 2026-12-22 — The turf of the hobbit homes in Bree no longer hangs into the houses behind them or buries the pavement.

## 2026-12-22 — Dungeons, castles and towers keep their stone ceilings.

## 2026-12-22 — The key window shows a key as bound only when it does something without a modifier; the guide's slot picture shows no fixed keys.
