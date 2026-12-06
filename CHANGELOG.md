# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-06 — Indemma now has a macOS build for Intel and Apple Silicon Macs, for testers: it is unsigned, so the first time open it from System Settings > Privacy & Security > Open Anyway.

## 2026-12-06 — Room sounds no longer pass through floors, rivers sound as one steady sound along their rooms, one distance curve sets loudness and dullness, and effects and notifications can be switched off

## 2026-12-06 — Rooms now sound of what their words describe, from where it is: streams, rapids and waterfalls, dripping water, forges, mines, creaking wood, bells and falling stones, louder as you walk up to them.

## 2026-12-06 — #audio {play|loop|stop|list|volume|mute|unmute}: start and control sounds from the command line, keys and #action bodies

## 2026-12-06 — A new report lists models nothing draws and the sides that draw one model nearly everywhere; fixes follow.

## 2026-12-06 — The newcomer guide is complete: 26 illustrated pages, each picture drawn in a traveller's-notebook style from the game itself, walk you through what Indemma is, how the world is drawn (instances, miniatures), the views, walking, the interface, the room card, the Log and Transcript, the built-in client, the stat panel's mode letters, palettes, doors, skills, inventory, shops, the maps, quick tells and MMapper; the views page sets a new Settings › Interface › New characters start in (high view, third person or first person) and the third-person mouse; later starts show the pages as a larger, easier-to-read slide show beside the start window.

## 2026-12-06 — Floors, mountain rock, ice and snow, weather and some kit rocks and leaves now load compressed for the graphics card: about 29 MB less video memory, with the mountain's maps in the high-quality format.

## 2026-12-06 — A newcomer guide on the start-up screen: on the first start it walks through 26 illustrated pages (what Indemma is, how the world is drawn, the controls, the built-in client) with the game's own settings on them and the data collection question asked once; later starts show the pages as a slide show beside the start window, and Game › Guide… opens them any time.

## 2026-12-06 — Casters face their target squarely with both hands raised (Spell_Double clips); self spells no longer throw; the spell glow sits between the hands

## 2026-12-06 — The world has a sound of its own: fields, woods, hills, mountains, marshes, caves and tombs each play their ambience, with crickets at night and rain over them, crossfading as you walk.

## 2026-12-06 — Each area now has its own music (Lewis Buckingham's), fading slowly from one area's track into the next; Settings > Sound sets the fade length.

## 2026-12-06 — Release builds ship with their shaders compiled ahead: a first start is a few seconds shorter, and later starts no longer stall on shader loads (worst frame 958 → 175 ms); the download grows by about 80 MB (PERF.39)

## 2026-12-06 — Graphics > Dynamic resolution (off by default): the render scale steps down a notch while the graphics card falls behind, and back up when it has room (PERF.24)

## 2026-12-06 — The launcher's Reset no longer reports its own log as not deleted on Windows.

## 2026-12-06 — The world is built by the new bake: the map is now kept as text in the project (data/map), and a small map edit rebuilds only what it touches. It is the same world, loaded from the bake's binary files (faster loads). Four wrong down exits are gone and the map's exit corrections are kept. Front stairs before spaces entered only up or down no longer depend on the land (FIX.927)

## 2026-12-06 — Spells now have one table (guild, level, school) and every cast, drawn or not, gives the sound engine its moments

## 2026-12-06 — A fresh overlay compile with unplaced keys no longer stops on a script error.

## 2026-12-06 — Spells now show their impact on the one struck: harm and dispel evil gather and burst round the target, colour spray, chill touch, smother, black breath and call lightning have their own looks, earthquakes shake dust from the floor and drop debris indoors, killing spells end bigger, and sanctuary, armour and shield glow faintly around whoever has them.

## 2026-12-06 — Spells now land with a visible impact: a fireball bursts and engulfs its target in muted flames, lightning flashes and crackles over the body, each magic missile dart flares as it strikes, burning hands licks flames over the target's front and shocking grasp jolts with sparks; casters turn to their foe and a broken cast fizzles away in a soft puff.

## 2026-12-06 — Spells now show restrained effects: light gathers in the caster's hand and the caster turns to its foe, a fireball flies as a glowing ball with a trailing tail and engulfs its target in muted flames, magic missile fires bright darts, burning hands throws a cone of fire onto the target, shocking grasp crackles at the touch, and broken casts fizzle or backfire.

## 2026-12-06 — Spells now show restrained effects: light gathers in the caster's hand, a fireball flies as a burning orb and engulfs its target in flames, magic missile fires bright darts, burning hands and shocking grasp have their own fire and crackle, and broken casts fizzle or backfire.

## 2026-12-06 — Spells now show effects: light gathering in the caster's hands, a burst when the spell goes off, a fizzle or backfire when it breaks, and their own looks for fireball, magic missile, lightning bolt, burning hands, shocking grasp and heal.

## 2026-12-06 — A dwarf casting a spell keeps a whole face: the mouth, chin and beard now turn with the head instead of twisting under it, on every body.

## 2026-12-06 — Settings has a Sound tab, and the row above the minimap has sound switches: mute, music, ambience and volume. Nothing plays yet; the area music comes next.

## 2026-12-06 — Arrows of ways up and down in caves no longer sit inside the rock or under its rim.

## 2026-12-06 — Ruined cottages, houses and cabins that were given a ruin model now show it instead of standing as bare floors.

## 2026-12-06 — Doors into small buildings and ruins standing on the land now hang inside their own doorway instead of as a full-size door in the open field beside them.

## 2026-12-05 — Choosing a body in the profile editor no longer freezes the window while shaders compile: the new figure appears once it is ready.

## 2026-12-05 — The launcher and the boot splash show the Indemma logo screen: the name, its tengwar and what the Quenya means

## 2026-12-05 — The launcher can reset to a fresh start (settings, profiles, caches; optionally the downloaded game)

## 2026-12-05 — Graphics settings have a "Dim when unused" row: a game window out of use draws 10 frames a second by default, 30, or every frame (Off).

## 2026-12-05 — Doors inside miniatures (towns and buildings drawn at a smaller scale) now show their leaves and secret covers instead of empty arches.

## 2026-12-05 — A moor side whose exit is one-way no longer shows the neighbouring room's way into Rivendell (7487 east, 7488 south; 43 such sides).

## 2026-12-05 — An exit to several rooms is drawn to the room whose way leads back (Sinister-looking Cave 6919 up to 119854; 12 such exits).

## 2026-12-05 — Arrows of ways up and down in caves stand in the cave's hollow, not in the rock past it.

## 2026-12-05 — A way up in a cave is never seated past its own room's wall; the storey under it meets it.

## 2026-12-05 — A house model now faces the same way in the game and the bake, so a house no longer shows two doors on one way (118096).

## 2026-12-05 — A fresh overlay compile with unplaced keys no longer stops on a script error.

## 2026-12-05 — The first view of the world opens faster: the land's pictures of the mountains and their rock are made while the game loads.

## 2026-12-05 — One exit rule, ExitRule, decides what a map exit is in the game and in the bake

## 2026-12-05 — FIX.925's record carries the first slice's hand-off

## 2026-12-05 — Every bake step and tool asks one exit rule whether a map exit is an exit

## 2026-12-05 — The bake reads a way the map flags NO_MATCH as an exit, as the game draws it: sides crossed by such a way are no longer cliffs

## 2026-12-05 — The broken-looking barmaid townsfolk model is gone from the game.

## 2026-12-05 — Seven tickets for spell, skill and command effects (study in indemma-knowledge)

## 2026-12-05 — Headless probes stop after 200 script errors instead of filling the disk with the same error.

## 2026-12-05 — The vertical-ways census holds buried cave arrows at 44 rooms, down from 92.

## 2026-12-05 — Developer tests only: three Godot checks follow the shipped third-person mouse look, the one side drawer and the room keys again.

## 2026-12-05 — Arrows of ways up in caves no longer sink into the rolled cave floor

## 2026-12-05 — Three town doorways whose city had no wall there (115146, 115198, 13228) now stand in a course of rock, hedge or fence with a gap the door fits.

## 2026-12-05 — The ways census's ceilings fall to the landed world's counts

## 2026-12-05 — A way at the side of a sloping cave stands on its own room's floor, its arrow no longer under the ground

## 2026-12-05 — The game no longer freezes for several seconds when the first rooms around your character appear: the walls and doors table is read while the game loads.

## 2026-12-05 — Game > Graphics has a Shadow cascades row: 2 draws the sun's shadows faster, 4 keeps them sharpest near you; Laptop and Balanced use 2, Full 4.

## 2026-12-05 — Developer tests: a tour may not hold the game's main thread past 100 ms more often than today.

## 2026-12-05 — Developer tests: a tour may not hold the game's main thread past 100 ms more often than today.

## 2026-12-05 — Tree shadows "Near" now stays round your character at every zoom (it vanished once you zoomed out a little), and small props and clutter no longer thin out round you when you zoom out; how far small pieces are drawn now follows their size.

## 2026-12-05 — The game starts faster: the world's shipped edits are read as one ready file instead of being merged every start.

## 2026-12-05 — Way-out-only fronts carry an allowed reason for drawing nothing

## 2026-12-05 — A way down's arrow in a cave no longer hides in the rock

## 2026-12-05 — Stairs and ladders no longer stick into a room drawn over part of their own

## 2026-12-05 — No more blue strips beside rooms placed off their cell on the world's land

## 2026-12-05 — A place whose name says village or town is drawn as one by the same words everywhere; a ruined farm's gate stays a gate

## 2026-12-05 — A place you can only leave (the Lonely Hill and 20 others) no longer shows an entrance outside

## 2026-12-05 — Places you set by hand as a house or hut keep that look even where their group says village

## 2026-12-05 — Walking past walls and hedges stutters less: their pieces are prepared off the main thread.

## 2026-12-05 — A press on your hit-point bar that you let go off the bar, or end with a right click or Escape, now changes nothing.

## 2026-12-05 — A click on your hit-point bar sets your wimpy to the hit points at that point, and a new button beside the bar (bindable to a key) sets wimpy 999 to flee at the first blow.

## 2026-12-05 — Developer tools: every part of the game that works each frame is named in the frame log.

## 2026-12-05 — The bake's people and reading facts steps run on a local piece store (ADR 0256): a map or hand edit recomputes only the rooms it reaches.

## 2026-12-05 — The game's frame log now records how long the graphics card took for each frame, for finding slow scenes.

## 2026-12-05 — The game's frame log now says how long the graphics card took each frame, so slow frames can be told apart: the card's or the game's own work

## 2026-12-05 — Developer tools only: perf tours and quick perf probes stop when the world loaded without its land, instead of measuring a world far lighter than the game's.

## 2026-12-05 — A game window you are not using (another window has the keyboard and the pointer is outside it) now draws only 10 frames a second, so the graphics card rests; the game keeps reading MUME and the transcript as before, and draws fully again the moment you click, type or move the pointer into it.

## 2026-12-05 — Developer tests only: the profile and HUD checks read the transcript the current way again.

## 2026-12-05 — Closed doors and the rock covers of secret ways fade with their wall again when they stand between the camera and you

## 2026-12-05 — Third person: the mouse turns the camera as shipped (Settings › Interface › "Mouse turns the camera in third person"; Escape frees the pointer).

## 2026-12-05 — Hornets, queen bees, butterflies, merlins and every lion wear the bodies made for them; old superseded bodies no longer ship.

## 2026-12-05 — Werewolves, lions, bees, toads, swarms, broomrape and two room-line wargs and uruks now wear the bodies made for them.

## 2026-12-05 — A new worktree shares the main checkout's imported models by hard links instead of a 3.5 GB copy

## 2026-12-05 — Test runs record how much memory each Godot really took, and the test machine's load and slot limits are its own settings, so tests wait less for a free slot

## 2026-12-05 — A warm start lets you click Play as soon as the world is ready; the shader check goes on under the small progress line

## 2026-12-05 — the town sides check counts a side a way is walked through (the side stage's corridor) as a way out, whoever walks it.

## 2026-12-05 — kit doorways are the room's own kit's arch, never the dungeon kit's gate outside a stated dungeon

## 2026-12-05 — No flat blue hole beside the Prancing Pony: where a building's rooms stand in a town's own frame off their cells, the ground round them now gives way only to their floors.

## 2026-12-05 — kit doorways are the room's own kit's arch, never the dungeon kit's gate outside a stated dungeon

## 2026-12-05 — A model made for a mob is now always the one drawn for it, and the release check fails on any shipped model nothing uses.

## 2026-12-05 — A place a hand calls a village, or whose name says village or town, is drawn as a village, not a cottage; a one-level house no longer takes a two- or three-storey model.

## 2026-12-05 — kit doorways are the room's own kit's arch, never the dungeon kit's gate outside a stated dungeon

## 2026-12-05 — On a start whose shaders are already prepared, the shader warm-up no longer pauses between its batches.

## 2026-12-05 — On a start whose shaders are already prepared, the shader warm-up after the first view no longer waits 1.5 seconds per batch, so online Play opens much sooner.

## 2026-12-05 — kit doorways are the room's own kit's arch, never the dungeon kit's gate outside a stated dungeon

## 2026-12-05 — FIX.793's record notes the lines a miniature or model owns but another key also lays.

## 2026-12-05 — An upper storey's walls stand on its own floor and no longer hang down over the room below (FIX.793).

## 2026-12-05 — Foam on lakes, rivers and banks is dark under rock, lit as the water is

## 2026-12-05 — The wall round a plank door is built of its room's own wall kit, never the dungeon kit (FIX.793).

## 2026-12-05 — A small room drawn over another keeps its walls on its own floor, not on the floor below (FIX.793).

## 2026-12-05 — The default bindings' Alt peeks and the ghost's way home work on macOS (Godot calls Alt "Option" there); a release build's console lines are written at once.

## 2026-12-05 — The minimap tints dark and no-sundeath rooms in MMapper's own default colours

## 2026-12-05 — Cave shells bake again where a jamb's lintel is only two columns wide.

## 2026-12-05 — The frame log now says how long each frame held the game's main thread, with a summary each minute, and the performance tour reports it.

## 2026-12-05 — The land is cut for a room's own floor exactly where that floor is drawn, so a room placed in a building's own frame off its cell (the Prancing Pony's door) no longer leaves a flat blue hole beside it (once the land's cut reads it).

## 2026-12-05 — A way down in the open land (stairs, slope, ladder, rope) is now seen through a real hole in the ground, with its well and stairs going down, instead of flat stairs painted over a black patch.

## 2026-12-05 — The bake decides a twin wall's hold in one call (FIX.793).

## 2026-12-05 — Doors on an instance's border stand in their wall: the gate's hedge, fence or stone course is laid on its own side instead of the leaf hanging alone.

## 2026-12-05 — internal, FIX.792 leftovers (no change to what is laid).

## 2026-12-05 — Cave ceilings, walls and floors now meet edge to edge, so the cave lid no longer tears open (118902 Lofty Cavern).

## 2026-12-05 — Under rock the water's foam and the light through a water's surface go dark with the cave, every opening's dark takes its colours from the cave's own dark, and a closed room of an instance no longer shows a sky behind it.

## 2026-12-05 — FIX.793 ticket: the S3-rest slice's measurements and hand-off

## 2026-12-05 — From the river under Tharbad's bridges the bridge over you is seen through, as over any swimmer.

## 2026-12-05 — Walls: two rooms side by side in one cell, or on lines a rounding apart, no longer lay two courses on one line; rock-cut kit faces no longer wear the dungeon kit

## 2026-12-05 — A place a hand calls a village, or whose name says village or town, is drawn as a village, not a cottage; a one-level house no longer takes a two- or three-storey model.

## 2026-12-05 — The vertical ways census now gates: its three classes and the unfitted plates are held to ceilings that only fall.

## 2026-12-05 — The land under a room the hand moved half a cell or drew over two cells now follows where the room stands, not the cell it was authored on.

## 2026-12-04 — From a river under a town's streets (Tharbad's Greyflood) the town, its bridges and banks are drawn, not the river alone in a bare plain.

## 2026-12-04 — a door's wall, depth and seat are read only from the side stage's answer; the game refuses an unfinished bake's rows

## 2026-12-04 — The data collection program now says what a bug ticket will send: the game's errors, versions and system information.

## 2026-12-04 — a door's leaf hangs on the face whose wall the side stage laid (its seat); a kit door that cannot stand gets its course

## 2026-12-04 — the registry names one owner for what stands on a way's faces (face.wall)

## 2026-12-04 — a door's leaf hangs on the face whose wall the side stage laid (its seat), not on face a by default

## 2026-12-04 — Rivers inside instances run as one body: Tharbad's Greyflood flows through its water gates and under its bridges with no dam of land or dry hole, between banks, and on past the town in a wandering course

## 2026-12-04 — the side stage gets the one writer of what stands on a way's faces (face.wall), not yet called

## 2026-12-04 — The layout pipeline smoke test is green again and checks that its reference loader marks the map the same way.

## 2026-12-04 — The minimap draws the exits between rooms in the same yellow as the normal view.

## 2026-12-04 — The minimap draws lines between rooms that are not a step apart, one-way arrowheads, stubs to other levels, and the map's own texts, lines and arrows as MMapper does

## 2026-12-04 — Random exits keep their open side and arrow, with the magic mist at the exit (FIX.902); the mist is checked on ways to rooms not across their side.

## 2026-12-04 — A cave entered from the river under a bridge now shows a dark opening in the bridge's stone abutment instead of a rock standing in the water (Tharbad's crack into A Dark Tunnel).

## 2026-12-04 — Shire hobbit holes no longer wear a house's entrance, and the small turfed hobbit hole stands again, sunk into its hill.

## 2026-12-04 — A way down from a room up in a tree is a ladder, never a slope or stairs taken from the words of the room below

## 2026-12-04 — The cave shell cuts a way's opening where the game draws the way in rooms larger or smaller than one cell (104839's way up was cut 4.1 units off its rope).

## 2026-12-04 — A way down from a room standing over a building (a tree's deck, a roof) is no longer covered by a pale slab under its floor.

## 2026-12-04 — A keeper with no free spot in view no longer stands in a doorway.

## 2026-12-04 — Landing refuses a verified world the store does not record yet, and a text landing no longer pays the fact-registry check.

## 2026-12-04 — Landing tools: an unverified fresh world is refused, the fact registry is checked after each merge (FIX.900)

## 2026-12-04 — the side stage's hand lines answer in the bake's one hand receipt book (hand_receipts.json), not a second record

## 2026-12-04 — Every exit of the map keeps its way open and checked, and a doorway frame no longer stands alone where nothing walls its side.

## 2026-12-04 — A hand spec's check no longer fails on a hand place already on the known lost list; it names it as known

## 2026-12-04 — A side facing a cell a room moved out of is laid on that cell's land when its own pieces cannot stand, in the bake as in trials.

## 2026-12-04 — Hobbiton's small holes and Combe's quarter-cell rooms keep their whole flat floor beside their neighbours

## 2026-12-04 — Cave mouths up out of a river are counted by the seat census and entrance report, and a torn bank pocket is the rock at the water, not an unlaid way.

## 2026-12-04 — A building whose main door has a hand-made model no longer splits off its plain second door as a second building.

## 2026-12-04 — A house drawn inside a field or square keeps its whole floor; a building's storeys on one plot no longer split it between them.

## 2026-12-04 — The shader warm-up's log line now says how its time splits between building and waiting.

## 2026-12-04 — A map load that fails no longer keeps online Play waiting, and the room cache no longer drops every room after the game was once pushed into swap.

## 2026-12-04 — A start whose shaders are proven ready builds the world at once; online Play waits, saying how far, until the world can run; the room cache's memory share now covers the whole game.

## 2026-12-04 — The start-up log and its last line now say how much memory the game holds, and warn when it is over half the machine's RAM.
