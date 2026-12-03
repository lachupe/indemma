# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-03 — Riding shows: your character sits on the horse you ride, and other riders sit on their mounts

## 2026-12-03 — A package resumed with new branch commits takes them even when another package is queued meanwhile (T.0)

## 2026-12-03 — MAPEDIT.1314 (Tharbad river cave with no mouth) gets its cause and fix; FIX.830 merged into it.

## 2026-12-03 — FIX.830 filed: the Tharbad river cave under the bridge draws no mouth.

## 2026-12-03 — Finds and map requests no longer print "Parse JSON failed" when the project's server answers something unreadable; the log names the trouble once and the outbox waits

## 2026-12-03 — Landed fixes reach the picture check and the changelog even when their commit ends with an attribution paragraph (T.0)

## 2026-12-03 — Looting and then opening the inventory no longer freezes and crashes the game (the equipment doll's layout went round without end)

## 2026-12-03 — Houses are drawn larger up close: as big as their plot, their storeys and their people's door allow

## 2026-12-03 — A house's entrance model now always follows what its words say (a farm, a lodge, a shelter), never an older tool's pick

## 2026-12-03 — A package stages the tied tickets whose rooms it changed for pictures itself; weak verdicts become retakes; test-only tickets close on their gate (FEAT.468)

## 2026-12-03 — With the built-in MMapper the link mark at the top shows MUME's ping and packet loss ("Connected 28ms and 3%"), with jitter, min and max in its tooltip

## 2026-12-03 — A side with no exit beside a place built from parts (the ruins west of Fornost, Bree's hedge, the Old Castle of the Lone-lands)

is closed by the land's hedge, fence or wall wherever the place itself stands nothing on it.

## 2026-12-03 — Far off and zoomed out, houses now shrink as much as the trees around them, the house beside you too

## 2026-12-03 — The automatic examining has three modes, Disabled, Developer and Careful (which stops in a fight and waits 90 s after it), switches for exits, doors, mobs and items, and a mark at the top that shows and switches it.

## 2026-12-03 — The plan for cave rooms in tree crowns (silk tubes, not caves) is agreed and recorded.

## 2026-12-03 — A way up in a cave no longer shows half a cylinder of rock hanging in the air in the map view.

## 2026-12-03 — A door's opening is as tall and wide as its people's doors (a hobbit's lower, a troll's higher), from the folk sizes table

## 2026-12-02 — A gate's fence and a town's fence stand as tall as the fence along the side (2 m, the user's MAPEDIT.901), from one table

## 2026-12-02 — A door's leaf takes its size from the side record alone (part of one doorway size)

## 2026-12-02 — A door's leaf takes its size from the side record alone (part of one doorway size)

## 2026-12-02 — A door's leaf takes its size from the side record alone (part of one doorway size)

## 2026-12-02 — Secret doors get one drawer whose cover goes the moment the way is found (not yet used in rooms)

## 2026-12-02 — The bake writes one record per way through a side (window, leaf, cover, frame, states), the one source the game's door drawer will read

## 2026-12-02 — A way up in a cave now ends at the floor above wherever the cave's floor rises under it.

## 2026-12-02 — A ladder into a hand-placed space (the Grave Vault's, the Barracks') stands where its words put it again, its trapdoor with it.

## 2026-12-02 — Ways up and down are placed once by the bake, so a hole and its stair or ladder are always in the same place.

## 2026-12-02 — Hand map edits are named by their day as 2026MMDD, so a batch's day can no longer pass for a ticket number

## 2026-12-02 — The tools and the game now agree on which hand rows are valid, checked on shared rows

## 2026-12-02 — The bake and the tools read a storey's height and a cell's size from one place

## 2026-12-02 — Houses, farms, outposts and village icons on the open land no longer stand in an open field: the sides the game closes get the

land's fence, hedge, wall or bushes where the house itself does not stand.

## 2026-12-02 — The acceptance page shows the picture you sent beside the picture the fix was passed on

## 2026-12-02 — A ticket that needs your answer now waits as its own state and is never closed as done

## 2026-12-02 — A landing package keeps both sides of a ticket record's conflict instead of dropping the branch

## 2026-12-02 — One fact, one writer: a registry of what the player sees and who decides it, held by a test and the hand-over check

## 2026-12-02 — A ticket whose rooms a landing did not change can no longer pass its picture check (FIX.791)

## 2026-12-02 — Each map request's screenshot is kept with its ticket and shown to the verifier as the room before the fix (FIX.791)

## 2026-12-02 — 280 tickets the sweeps had staged without evidence are back in the pool; test tickets are proven by their tests on main (FIX.791)

## 2026-12-02 — Caves are no longer lit from behind: the far end of a hall goes dark instead of grey, the open sky no longer lights the land past it deep underground, and in third person a cave shows its walls and ceiling, cut away between the camera and the figure.

## 2026-12-02 — A lifted room sharing its rectangle with a room on the ground now has that room's land under it, so its floor plate matches the ground.

## 2026-12-02 — No grassy bank strip along the side under a small closed cave rock

## 2026-12-02 — The cave west of Underneath the Forest shows its own dark rock entrance, smaller, with no flat patch before it

## 2026-12-02 — The cave west of Underneath the Forest shows the small closed rock instead of a see-through arch

## 2026-12-02 — A cave the room text sets into a hillside on land too low for an opening shows the small closed rock instead of a liner standing on flat ground

## 2026-12-02 — A cave the room text sets into a hillside stands in a small knoll where the land is too low for a bare opening

## 2026-12-02 — Caves set into a hillside on flat land stand in a small round knoll instead of the closed rock

## 2026-12-02 — The 81 map requests of 2026-12-01 are tickets now: map edits as map edits, bugs on their root-cause fixes

## 2026-12-02 — Six map requests about houses and icons that leave closed sides open are now tickets under the walls fix

## 2026-12-02 — The Waterfall Path: the river runs north of every room of the path and falls beside Above a Waterfall

## 2026-12-02 — Above a Waterfall stands beside the Bottom of the Waterfall, leaving the river its way north of it

## 2026-12-02 — The acceptance round has its own skill; a room's description now outranks its name for land cover

## 2026-12-02 — A package whose gate is red because of one branch drops that branch and lands the rest (FIX.791)

## 2026-12-02 — A release that never lands can no longer push main's world out of the store (FIX.791)

## 2026-12-02 — The acceptance page opens only verified tickets; no tool reads "landed" from commit messages (FIX.791)

## 2026-12-02 — Ticket stages past landing need a landing's evidence; sweep notes are refused (FIX.791)

## 2026-12-02 — Landings mark a ticket landed only when a commit's `Fixes:` trailer names it (FIX.791)

## 2026-12-02 — Stairs out of caves no longer start on a lip of floor beside the wall.

## 2026-12-02 — Rock doors between caves no longer stand on a hump of floor by the wall.

## 2026-12-02 — A rule now checks that every way down's dark opening lies on the land, never standing up (FIX.524).

## 2026-12-02 — A cave's way up or down to a room beside now runs toward that room (60837 Chasm Trail).

## 2026-12-02 — Hand-placed items can now be written exactly and always draw as written (tests' bookkeeping).

## 2026-12-02 — Hand-placed items can now be written exactly (model, wall/floor/ceiling spot, facing, height in metres, tint) and always draw as written.

## 2026-12-02 — Entering a Blue Mountains mountain no longer hides it: it opens, lidless, its walls see-through.

## 2026-12-02 — The miniature walls census no longer reports Moria 37909's cleft as walled across.

## 2026-12-02 — A cave mouth a hand placed along its room's side (5706 west) is cut into the land where its model stands, facing the room.

## 2026-12-02 — Ladders, climbs and trees up out of caves now reach the floor above exactly instead of standing on a hump by the wall.

## 2026-12-02 — Cave walls no longer show a straight bright band running along them at head height.

## 2026-12-02 — Tunnels inside hollow trees and through Mirkwood's webbed canopy are now drawn as wood, bark and spider web instead of rock.

## 2026-12-02 — Ice caves no longer look stretched and streaked: each cave surface takes its own depth and grain.

## 2026-12-01 — Ways up and down in caves open through rounded holes lined with rock, not straight-edged gaps onto nothing.

## 2026-12-01 — Cave floors gather dirt toward their walls, worn off where feet go, dirtiest in lairs and troll holds; fungus and slime, mineral streaks and crusts show where the rooms' words name them.

## 2026-12-01 — Caves draw several surfaces in one hollow (rock, ice, hewn, earth, mud) by their rooms' words, with wet and moss over any of them; earth-dug tunnels take a round, lumpy burrow shape; troll holds (the Warrens and troll lairs) are sized for trolls.

## 2026-12-01 — Play offline's list is shorter (name, role, Discovery) with the details under it and Back beside Play.

## 2026-12-01 — The cave shell bakes on all cores, big caves split by storey and hidden way: the whole step from about 9 minutes to about 2, byte for byte the same.

## 2026-12-01 — The profile list keeps Continue alone at the bottom; Edit and Move aside… sit by the selected profile.

## 2026-12-01 — The cave shell bakes about a third faster (goblin-town 277 to 172 s on one core), byte for byte the same.

## 2026-12-01 — The cave shell has a byte-identity check (tools/cave_shell_identity.py) that proves a bake speed-up keeps every block, in minutes.

## 2026-12-01 — The login names which password MUME asks for (the account's or a character's), and Remember me says what it keeps.

## 2026-12-01 — The launcher starts the installed game within seconds when the update server cannot be reached

## 2026-12-01 — tools/store.sh pull now takes away pack files a new pack version dropped (kept first; restore brings them back)

## 2026-12-01 — The game is called Indemma everywhere: menus, the loading screen, the launcher and the release files; settings and profiles move over once at the first start.

## 2026-12-01 — The ground fixture test's frozen inputs follow FIX.662 (input 9ab8bbd8 -> 07b2d865 with the paths off, 09ea25cb -> e9364bcc with the paths on; the base's bytes unchanged), and the memorial test checks the petrified troll by its look and hand scale.

## 2026-12-01 — The unused Kenney and Quaternius kit files are gone (138 MB); the seven Quaternius animals stay only as animation sources for the Tripo beasts.

## 2026-12-01 — The trophies window shows a short line instead of an empty table when there is nothing to list.

## 2026-12-01 — The skills window's button is named Refresh skills; on a narrow screen the extra columns move to a details line for the selected skill.

## 2026-12-01 — The guild window shows the sessions left and the chosen skill's before Practise once or Practise N; narrow, advice moves to a details line.

## 2026-12-01 — Rooms under a hobbit-house model hide their walls as soon as the house's lid is built, not only once the camera looks.

## 2026-12-01 — Fixed: a town gate over lower ground no longer stands on a copy of its own gate under its foot.

## 2026-12-01 — The character select is a shorter list (name, level, availability) with the details and Info beside the selection, one Play [name], and Create character as its own step.

## 2026-12-01 — Changed: the inn's main button is Offer until the price is known, then Rent; Retire's confirmation names what it costs at that inn (FEAT.435).

## 2026-12-01 — Bree's houses on the hill side of the town now step up toward Bree-hill on stone terraces.

## 2026-12-01 — The login window asks one thing at a time (Continue, then Log in) and says how long Remember me lasts.
