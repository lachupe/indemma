# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-04 — Fixed a waterfront check that a new jetty reading turned red.

## 2026-12-04 — Logging in while the game still loads no longer leaves the room card at "At the menu", and the away card's line shows once.

## 2026-12-04 — Instances drawn on their own land (Harlond, Tharbad, Rivendell, Ost-in-Edhil) no longer end in a slab with stripes at the horizon: the land slopes down at its edge into a far plane, and the sea goes on to the horizon.

## 2026-12-04 — The pale sand band no longer runs up the River Lhun's valley past its mouth: low land is sand only within about a cell of the sea.

## 2026-12-04 — A figure or mount that was fidgeting when it walked off no longer keeps walking on the spot after it arrives.

## 2026-12-04 — Window polish: the shop names its purse and always shows the total, empty lists say so in the middle, "Level 100" where a character's class is unknown, the creation form fits without a scroll with Discovery beside the figure, portrait cards lose their stray numbers, the sheet names the character before MUME does and its purse clears the scroll bar, Reset palette stands under its picker, trouble words stand clear of their rings, the hit point figures read across the bar's fill, and Trophies no longer shows a second, dim Refresh.

## 2026-12-04 — Window polish: the shop names its purse and always shows the total, empty lists say so in the middle, "Level 100" where a character's class is unknown, the creation form's Discovery block lines up, portrait cards lose their stray numbers, the sheet names the character before MUME does and its purse clears the scroll bar, Reset palette stands under its picker, trouble words stand clear of their rings, the hit point figures read across the bar's fill, and Trophies no longer shows a second, dim Refresh.

## 2026-12-04 — A room's stone, its pale elven tint and a Dunlending village's earth streets now follow the same people as its walls and doors.

## 2026-12-04 — Who built a room is decided once, before the bake: walls, arches, doors, roofs and huts all follow the same people.

## 2026-12-04 — A room's builders are decided once (bake/folk.py, data/world/people.json): the towers, gates and huts follow that one answer.

## 2026-12-04 — A way down in the open land now gets room for at least a small trapdoor or hole on its flat ground where the land beside it is already level, instead of finding no place at all.

## 2026-12-04 — A release bake that fails part way now keeps its stages: the resume after a fix bakes only what the fix makes stale.

## 2026-12-04 — A made-up test map laid out like the game's takes its ways up and down from the rules, never from the real map's way records

## 2026-12-04 — Props sunk into the ground on purpose (pools, springs, ice mounds) stay sunk while flat props clear the floor.

## 2026-12-04 — Every room and place given a model by hand or census now draws it.

## 2026-12-04 — Exits to unmapped rooms keep their wall with a doorway gap instead of losing the whole side, and the exit census now checks exactly the ways the side builder kept clear.

## 2026-12-04 — Exits to unmapped rooms keep their wall with a doorway gap instead of losing the whole side, and the exit census now checks exactly the ways the side builder kept clear.

## 2026-12-04 — Flower beds, fountains, rugs and chessboards no longer flicker where they meet the floor; scattered bones and other littered props grow in number as you zoom in and thin out as you zoom out.

## 2026-12-04 — The side census now fails any wall, cliff or other closing piece drawn across a real exit's opening, map-wide; exits with an unknown direction are listed in the edge bake's report

## 2026-12-04 — From inside a house, a neighbouring house's walls no longer stand round its model; a building's inner walls show from its own rooms.

## 2026-12-04 — Mobs and keepers stand by one floor rule: a keeper stands in front of his counter and keeps out of the doorway; a figure's size comes from one table.

## 2026-12-04 — A well, fountain, ruin or tent seen from the next room is no longer drawn twice.

## 2026-12-04 — Checked the caves on steep land (Dark Cave, Goblin-town, Troll Cave, A Dank Grotto): their rooms are drawn apart, and their mouths stand open on the land.

## 2026-12-04 — The Entranceway's door (Far Downs) is held by the floating-model check again; it stands on its ground.

## 2026-12-04 — The check that no entrance model stands in water now knows the rock at the water of a cave entered from a river (A Small Water Cave by the Green River).

## 2026-12-04 — A cave entered by climbing up out of a river now has its dark mouth cut into the cliff over the water, at the height the climb reaches, instead of a rock standing in the stream.

## 2026-12-04 — Hold Keypad Enter (or press and hold OB · DB · PB) to see MUME's stat in the lower right, with the effect icons beside each effect; it stays at least 3 seconds and goes when you let go.

## 2026-12-04 — The stables model at Jasper's Tavern's west way stands again; a hand's model is never folded into another door's house (FIX.707)

## 2026-12-04 — The Zaugurz crack is checked as a room inside the Outpost, as the user placed it (FIX.706)

## 2026-12-04 — Lamps set along the walls of a cave tunnel hang on its rock, never inside it (FIX.667)

## 2026-12-04 — Hold Keypad Enter (or press and hold OB · DB · PB) to see MUME's stat in the lower right, with the effect icons beside each effect; it stays at least 3 seconds and goes when you let go.

## 2026-12-04 — Bree's West Gate has its two watchtowers again

## 2026-12-04 — Town spaces no longer stand closed box houses where a room was only moved (Tharbad); an instance's way-out ground lies on its entrance's storey only; town smokes assert rules instead of room counts.

## 2026-12-04 — Hold Keypad Enter (or press and hold OB · DB · PB) to see MUME's stat in the lower right, with the effect icons beside each effect; it stays at least 3 seconds and goes when you let go.

## 2026-12-04 — Houses in Bree's villages and other small places no longer stand on pale square plates; their ground is the land around them, as for every other house.

## 2026-12-04 — A hidden way down shows only its cover until you find it; capture views can aim at a room's way up or down

## 2026-12-04 — Ways down with a door get a trapdoor that opens and shuts, and ropes hang straight from their opening instead of becoming ramps

## 2026-12-04 — Ways down on small plates in natural rooms become a small dark hole with a rope; in built rooms a trapdoor

## 2026-12-04 — Ways down on small plates become trapdoors instead of hanging off the land; a door over a way down covers its whole opening, and a hidden one shows a cover until found

## 2026-12-04 — Ladders, climbs and ropes up and down now stand against a wall, cliff, model, tree or a bridge's side; a bridge's way down is a ladder beside its deck on the bank; a climb with nothing to lean on becomes stairs or a slope.

## 2026-12-04 — Each bake now writes which hand height lines it applied, moved or left to another stage, with the reason, instead of silently skipping some.

## 2026-12-04 — A way's end in a cave or on natural ground is an irregular dark opening with stones round it, a rope or ladder over its rim and an arrow on the floor pointing at it

## 2026-12-04 — A way's end in a cave or on natural ground is an irregular dark opening with stones round it, a rope or ladder over its rim and an arrow on the floor pointing at it

## 2026-12-04 — A way's end in a cave or on natural ground is an irregular dark opening with stones round it, a rope or ladder over its rim and an arrow on the floor pointing at it

## 2026-12-04 — A way's end in a cave or on natural ground is an irregular dark opening with stones round it, a rope or ladder over its rim and an arrow on the floor pointing at it

## 2026-12-04 — After being thrown by your mount (ZBLAM) and remounting, your figure rides on with the mount instead of staying behind on the ground.

## 2026-12-04 — Release updates no longer re-download unchanged libraries and packs: builds give the same bytes for unchanged files.

## 2026-12-04 — A horse (or any figure) no longer keeps running on the spot after quick moves: every way a walk ends now stops its gait.

## 2026-12-04 — Normal-mapped models shade without tangents and without the renderer's warning; their bumps face the right way under every renderer.

## 2026-12-04 — Effects no longer float words over the character, except armour, shield or sanctuary wearing off; hunger and thirst say nothing.

## 2026-12-04 — After being thrown by a mount (ZBLAM) the character gets up at once instead of after about 15 seconds.

## 2026-12-04 — The Ride letter (R) can be clicked right after leading a horse.

## 2026-12-04 — Before login the start windows stand in the middle again, and the start-up Details window no longer jumps as its lines change.

## 2026-12-04 — The embedded core's binding catches in one place, and a test forbids a method that skips it (FIX.823)

## 2026-12-04 — Tests: a stale quick bake, a compile error or an unready worktree each give one clear line instead of many reds; found_equivalence_smoke no longer crashes now and then

## 2026-12-04 — The console no longer fills with "requires tangents" warnings, and normal-mapped models shade with a right surface frame on walls and pieces the game builds itself.

## 2026-12-04 — A broken or unknown message from MUME no longer crashes the game: the embedded core ignores it, or closes the link with the reason (FIX.823)

## 2026-12-04 — A long script or line no longer fails the gate; gdlint only warns about it.

## 2026-12-04 — The cave shell's kept tasks are found again whatever number of processes baked them (a busy machine baked two storeys twice).

## 2026-12-04 — Cave halls get their masonry facts from a plain found run

## 2026-12-04 — Bake: stage 2 reads stage 1's surface back again and the cave shell keeps its unchanged caves (about 4 minutes less a release once warm).

## 2026-12-04 — Walls: each stretch of a side is laid by one owner chosen before anything is laid, a miniature or instance behind it first; no double walls and no wall taken away after laying.

## 2026-12-04 — The house models a rule chose now live in their own census layer under the user's hand layer; pictures unchanged.

## 2026-12-04 — A found run may record masonry and chamber facts (FIX.816).

## 2026-12-04 — The cave drawer's word lists are named whole, so the word-list check sees them (FIX.816).

## 2026-12-04 — Moria's passages and mines read as hewn rock are drawn as cut rock; its halls keep the dwarven kit (FIX.816).

## 2026-12-04 — Who draws a cave room (the rock shell or its builder's walls) is decided once, by the masonry rule, and recorded; tunnels whose readings say hewn rock or dug are cut rock where no place states its walls

## 2026-12-04 — Buildings drawn where they stand take their model from their words as every house does; in the Shire a hole only where the words say hole, burrow, bank or smial

## 2026-12-03 — Landing merges fact registry rows by id (FIX.854)

## 2026-12-03 — Landing tools: a resumed package verifies its world itself, the store keeps main's world through repeated package pushes, a checkout left behind is a red exit 7, job.sh keeps arguments whole (FIX.852, FIX.853, FIX.740, FIX.856)

## 2026-12-03 — Hold Alt to see when each line of the Transcript and the Log arrived; the times blend in at the left and go when you let go. Settings › Log and Transcript › Always show times keeps them.

## 2026-12-03 — The HUD palette menu names today's palette "Claude"; palettes are now files in data/ui/themes, and a user's own can go in user://themes.

## 2026-12-03 — Your own key bindings to the old transcript toggle and key hints keep working after the bindings update.

## 2026-12-03 — The minimap reads where rooms stand through one source, ready for a player's own MMapper map (no visible change)

## 2026-12-03 — Ctrl+T now cycles the view: a tap toggles between the world and the opened-up log, holding Ctrl and tapping T steps through a small strip; mood, spellcasting effort and alertness lists can be put on keys the same way (#cycle mood), Alt's key hints are a peek (#peek reveal), and the keys window warns when a combo makes a key run on release.

## 2026-12-03 — A secret way into Tharbad's underground (the bookcase in the Illusionist's House) counts as an entrance again

## 2026-12-03 — A house the bake could seat nowhere now stands inside its room in front of a rising face, never inside the hill (7816 E's ruined cabin).

## 2026-12-03 — The seat and found tool tests follow the rules as decided: a hand's exit place made in the editor takes effect at the next bake, and the bake input's shape is read from its one schema

## 2026-12-03 — Exits: every exit of the map now has its own way, also in mazes and forests where the room across leads elsewhere; where another room's wall stands over a way, the wall stays whole and the way shows a marker naming where it leads.

## 2026-12-03 — Bushes, hedges, grass and flowers on a hillside grow out of the slope instead of floating over its low side.

## 2026-12-03 — Ways up and down between cave rooms side by side on two storeys are now a ramp (steps or a slope) through the rock between them, seen from both rooms (FIX.795 step 3).
