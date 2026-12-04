# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-03 — The Redhorn road's steps are all walkable again, and the drop west of 15269 is a cliff: the height solve no longer lets a step past the walk limit or flattens a drop the words state.

## 2026-12-03 — A reloaded overlay lays the spaces entered up or down out exactly as the load does: their way spots are read from the way records alone, never from a stored copy in found_land.json

## 2026-12-03 — Every way into a place now draws exactly what the bake decided for it; Tharbad's river cave north has its rock at the water

## 2026-12-03 — Walls: a wall a storey up no longer counts as standing in a way below it; the hand's side lines are laid as drawn or as the nearest kind of their family, and the report says which.

## 2026-12-03 — Walls: where two rooms' walls or courses stood on one stretch (twins, rooms back to back, a room drawn inside another), one now stands; cave mouths close the rest of their side; hand side lines win over town and yard courses and are reported when they cannot stand.

## 2026-12-03 — The doors package's stand-in catalogue and docs follow the one door drawer.

## 2026-12-03 — A lantern, a candlestick or pottery the room's words put on a table, a cart, a counter or a shelf stands on its top, not hung on a wall or set along it (the lantern on the mine cart in the Abandoned Mining Tunnel).

## 2026-12-03 — Keys can run on press, on release or while held (press:, release:, hold:), and two-key combos like W+E work without Shift; every key the game reacts to is now a rebindable binding.

## 2026-12-03 — A creature that stops fighting you is no longer shown as still fighting, and a keeper's Rent comes back after a fight.

## 2026-12-03 — Settings are kept by one store of sections; an older settings file loads as it was.

## 2026-12-03 — Open windows hold still when a fight starts; with a group the inventory and windows fit under (or just over) the roster

## 2026-12-03 — The avatar's state row says "riding" while on a mount, for the player and for group members in the same room

## 2026-12-03 — Each avatar's status row now starts with its state: standing, fighting (red), resting, sleeping, incap, or dead for 90 seconds after a death

## 2026-12-03 — In a fight the fight line reads like MUME's prompt: your hit points, the target and its condition, and who is tanking ("→ you" in red).

## 2026-12-03 — Tests follow the window area for Settings.

## 2026-12-03 — Windows and the inventory may use the screen up to the player's HP bars, above the action bar and off the minimap.

## 2026-12-03 — The character list shows MUME's "retired" as MUME's word without dimming or reordering the characters.

## 2026-12-03 — The loading line in play no longer covers windows or the action bar, windows keep off the minimap, the character list marks only retired characters, and every dialog marks its default choice.

## 2026-12-03 — Shop, trophies, settings and the character sheet keep their head, foot and size whatever they show

## 2026-12-03 — Hovers on items, spells, skills and effects keep their full information; the hover over room props no longer says where they came from (room details does).

## 2026-12-03 — The interface follows one UI guide: one UI scale, a quieter loading line and a wider character select, a tidy lower-right HUD corner, a reworked character sheet, the service windows (shop, guild, inn, trophies, skills, loot) on one list look with one row of buttons, and a Settings window sized to its content.

## 2026-12-03 — The character sheet shows its figures as data: a lead block with the portrait and hit points, mana and moves as bars; OB, DB, PB and Armour as tiles; experience and travel points as bars; the rest in aligned rows; the ability sets are asked from their column heads.

## 2026-12-03 — The Settings window is sized to its content, with one row look (words left, controls in one column, keys right, notes under) and headed groups

## 2026-12-03 — The trophies, shop, guild, skills, inn and loot windows share one list look, one sort by column heads and one row of buttons at the bottom; the shop has one search and one price column, the guild one Practise button.

## 2026-12-03 — The loading bar is one thin line along the bottom that never covers a window; the character select shows last login, retired and race again, with the character's details on the right and smaller rows that sort by their column heads.

## 2026-12-03 — The lower right is one tidy block with line-glyph system buttons that name themselves on hover; figures and modes say what they are and show when they wait for MUME.

## 2026-12-03 — The interface has one UI scale setting (View › Interface › UI scale; Auto grows half as fast as the window), windows use a smaller type, and every button lights the same brass highlight under the pointer.

## 2026-12-03 — Texts MUME sends to its viewer (board notes with `view`, `help -v`, books, mail) now appear whole in the Transcript under their title.

## 2026-12-03 — The room panel drops or adds a thing lying in the room as soon as MUME confirms a get or drop, together with the Ground drawer.

## 2026-12-03 — The transcript's chunk path costs less under fast text (FEAT.481 measurement).

## 2026-12-03 — The light around your character follows MUME's prompt light symbol, whoever carries the light; a lantern or ruby on your belt is drawn dark when snuffed, covered or out of oil.

## 2026-12-03 — In the real game the character no longer carries a lantern it does not have: the figure shows the light it really uses (a lantern, a torch, a glowing staff, a gem such as a red ruby on the belt), or none.

## 2026-12-03 — The ground loot dialog, the room card and the inventory's Ground drawer now name and pick up things on the floor by one rule.

## 2026-12-03 — Looting works from the inventory: a corpse or chest on the ground opens as a tab (Look in, Get all), its things drag to your pack or straight onto your figure, and pickups no longer stall during a fight.

## 2026-12-03 — Loot and herbs lying in a cave now rest on the cave's drawn floor, as the people there do, instead of floating over it or sinking into it.

## 2026-12-03 — The link from MMapper now survives any malformed message: invalid text, wrong field types, oversized names and lists are dropped and counted at the edge, proven by a fuzz test in the gate.

## 2026-12-03 — The game's link to MMapper now checks every package before the game reads it and spreads floods over frames: unknown or malformed messages are counted and dropped instead of reaching the game.

## 2026-12-03 — The inventory always shows the character figure beside what you carry, at every window size; drop an item on the figure to wear it, drag it off to remove it

## 2026-12-03 — Gates no longer fail on test_preview_bake while a landing package waits for the bake lock.

## 2026-12-03 — Landing merges of the facts registry survive branches that merged main twice; a wish-list pattern that does not compile no longer prints an engine error.

## 2026-12-03 — A flag at the top right files a map request as #createticket does; Game › How map requests work… explains them; the capture mark has a tooltip.
