# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-14 — The top of the burial mound west of the burial grounds now sits one cell west of the chamber below it.

## 2026-12-14 — Status board tracks now keep finished tickets in a Done / Archive folder and show refreshed track summaries.

## 2026-12-14 — FIX.1136's text names the X lock file without a machine path.

## 2026-12-14 — Two release-build faults found while building v0.2.2 are tracked (FIX.1135, FIX.1136).

## 2026-12-14 — The 0.2.2 update has its own What's new text in the launcher.

## 2026-12-14 — Replaced five more procedural props (bow rack, workshop tool rack, barracks wooden bunk, mine ore cart, fish-drying rack) with textured Meshy models.

## 2026-12-14 — The corner minimap now resizes freely into non-square proportions with a subtle hairline grip and displays a crisp circular Westmarch compass dial inside its upper-left corner.

## 2026-12-14 — Added half-timbered street gables, stone chimneys, wooden window shutters, coursed masonry/plaster/timber shader grain, multi-pane leaded casement windows, and round Hobbit windows to town houses and cottages.

## 2026-12-14 — Fixed orphan Button/Control cleanup when closing InventoryWindow or HUD pages.

## 2026-12-14 — Added touchpad gestures and Alt+Left orbit, Minimap context menu with Walk/Details/Copy #id and clickable Compass, 3D Fresnel hover glow with right/double-click #way door actions, Classical/Modern Room Info toggle with hold KP 5 peek, log links/collapse/context menu, and 22 curated room artworks with preview and lightbox.

## 2026-12-14 — Replaced procedural shop props (woven rug, produce crates, butcher block, bread oven) and Kenney market stall with textured Meshy models and added timber hitching rails outside inns and stables.

## 2026-12-14 — Town fountains now draw the weathered carved grey stone Meshy model instead of the untextured procedural fountain, and outdoor town streets and squares gain wall-base barrels, crates, benches and carts everywhere.

## 2026-12-13 — The Prancing Pony Inn and inhabited Meshy town buildings now glow warmly through their windows and dormers at dusk and night, and Mannish town buildings gain raised stone curbs, stone plinths and half-timbered overhanging upper storeys.

## 2026-12-13 — Buildings, roofs and props now show PBR roughness, specular and rain-wet sheen; town streets gain stone macro-variation, mortar moss, wall-base grime, feathered borders and reflective puddles; and Settings > Camera / #view oblique adds an Oblique 3/4 town camera framing preset.

## 2026-12-13 — Towns, Blue Mountains halls, caves and camps now cast warm amber street, lantern, torch, campfire and porch pools at dusk and underground on Enhanced Forward+, inhabited buildings glow with mullioned windows at night, and carried light sources emit HDR glow and tint the player light pool.

## 2026-12-13 — Graphics > Atmosphere (Enhanced) adds filmic AgX tone mapping, subtle HDR bloom, contact shadows, wet reflections, sky-tinted natural ambient and outdoor aerial depth haze on Balanced/Full presets while keeping Minimum/Laptop and Compatibility on Classic.

## 2026-12-13 — Board messages now wake a waiting session: `tools/status.py wait`, a Stop hook that will not end a turn with a message unread, and refused unknown receivers.

## 2026-12-13 — Things lying on a throne, in a rack or on any other fixture are listed under it and taken from it, and the loot dialog says why a take was not sent.

## 2026-12-13 — A deleted or changed native library descriptor no longer makes the baked room tiles read as stale, so rooms are not produced at run time after native library work.

## 2026-12-13 — The graphical Keymap overlay (Game › Keymap… or #window keymap) displays every bound keyboard, numpad and mouse input live with search, click-to-highlight and direct link to Client Settings.

## 2026-12-13 — Tickets: file FIX.1129, FIX.1130, and FIX.1131 from player intake.

## 2026-12-13 — A keymap overlay (Game > Keymap…, the ? key) draws the keyboard, number pad and mouse with what each key does, and a legend below.

## 2026-12-13 — The startup test plays an offline character again, so it checks the start and in-game windows instead of failing on an empty list

## 2026-12-13 — internal

## 2026-12-13 — internal

## 2026-12-13 — The login's "Use the terminal" now opens the command line with a way back to the form; "Remember me" is removed for now; nothing before the game reacts to right clicks; the start screen shows only Sound, Settings and Quit at the top.

## 2026-12-13 — The character select handles accounts of a hundred characters with search, side, race and class filters, sorting and pins, and a first login shows MUME's facts read only beside every Indemma choice.

## 2026-12-13 — A change to the UI theme no longer makes the baked room tiles read as stale, so rooms are no longer produced at run time after UI work.

## 2026-12-13 — New worktrees no longer stop on the retired gag native library

## 2026-12-13 — The status page's session output finds new sessions at once and keeps working while the board tab is closed

## 2026-12-13 — A fresh worktree no longer stops on a leftover libgag_index.so after the gag library was retired.

## 2026-12-13 — A call for rescue from your group shows a Rescue button on the quick bar, beside one for the member most hurt

## 2026-12-13 — Your Log rules (log-rules.json) are now #level lines in your Core file; the MMapper rule editor is gone from the Log menu, and Edit Line Fate… does the same job

## 2026-12-13 — The Log & Transcript settings hold one table of your gags, Log levels and marks with an On switch, Edit and Remove for each, and a Log line's menu has one Edit Line Fate… entry

## 2026-12-13 — Gags, Log levels and highlights now share one engine: #level and #mark join #gag, and the Log menu's Gag and Highlight open one Edit Line Fate dialog (your highlights.txt moved into #mark lines in your Core file, the old file kept as .bak)

## 2026-12-13 — Client Settings rework notes recorded on its tickets.

## 2026-12-13 — Client Settings opens from the capture tool and the menu under its new name.

## 2026-12-13 — Client Settings is one master-detail editor with six sub-tabs, a multi-line command editor with a live syntax check, and a Slots & Quick tab that replaces the skill picker popup.

## 2026-12-13 — Settings are now seven categories in three groups; Comfort lives under Gameplay & Discovery, keys and aliases under Client Settings.

## 2026-12-13 — The client ships a manual and a prompt that lets an AI convert a Powwow, TinTin++, Mudlet, JMC or zMUD setup into your rules files.

## 2026-12-13 — Aliases, keys and actions can be written over several lines in { } blocks, and saving from the editor keeps your comments.

## 2026-12-13 — Interface ships Spectral, Fira Sans, and JetBrains Mono, lifts Westmarch/Imladris/Gondor with distinct surface tiers, adds subtle character-aware Free Peoples and Dark Side engraved window ornaments (toggleable in Settings > Interface > Window ornaments), backs the top-right menu strip, fixes the Settings rail highlight, and expands the Settings workspace.

## 2026-12-13 — Double-click a room to walk there by the shortest way you know, stopping on a fight, a refusal, a movement key or Escape

## 2026-12-13 — Double-click a room to walk there step by step by the shortest way your character knows; a fight, a refusal, a step by hand or Escape stops the walk.

## 2026-12-13 — A change to a native C++ library no longer counts as bake code, so UI and engine-library work never needs a world bake.

## 2026-12-12 — The facts table lists the ticket priority and the page's priority requests

## 2026-12-12 — The status page keeps what you opened across refreshes, lets you set P0-P3 on any ticket row, and sends a quick message from each session card

## 2026-12-12 — The status page shows each session's live output in its own tab, with a message box and an Open in Claude link

## 2026-12-12 — Sessions hand ticket changes over at once and list a track's tickets in its goals row, so the status board shows them

## 2026-12-12 — On the status page, what you accept or answer leaves the open list at once and waits in a folded 'You decided' list until it closes

## 2026-12-12 — The status page shows a one-click #goto chip and the pictures for each ticket, tags sessions and senders laptop or arch, and hides sessions silent for over 36 hours

## 2026-12-12 — The status page fetches pictures from the test machine again, and its acceptance list matches what waits on you

## 2026-12-12 — The status page has tabs (tickets and machines first; acceptance, communication, landings, tracks and topics) and you can read and send board messages from it

## 2026-12-12 — The status page takes the user's acceptance: pictures to enlarge, Accept and Not yet, questions with You decide, Submit and let's talk; tools/status.py open starts it.

## 2026-12-12 — The 0.2.1 update has its own What's new text in the launcher

## 2026-12-12 — No more square grid in the grass of open fields.

## 2026-12-12 — Only the shipped default keys exist: the keys-classic and keys-f3-target layouts are no longer shipped

## 2026-12-12 — In third person the camera follows the mouse by default, also for installs that had saved the old default

## 2026-12-12 — The character setup page names its choices plainly: aliases and bindings imported from built-in templates, the default keys, Discovery options in words

## 2026-12-12 — Character creation: the body is chosen with the portrait; the portrait arrows change the body, and only bodies of the chosen race are offered

## 2026-12-12 — Clicking a figure while looking around or fighting no longer opens its examine card and frees the pointer

## 2026-12-12 — Rooms a hand placed inside an instance keep the hand's size and spot; neighbours no longer grow into them

## 2026-12-12 — Split plain water shaders to eliminate full-screen copies on Plain water and Compatibility, and trimmed redundant water, rock/roof detail, mountain noise, and road texture ALU.

## 2026-12-12 — Batched console transcript renders and scrollback trims, unblocked file reads from unrelated background I/O writes, moved command history serialization off the Enter send path, and removed the dead per-frame status string loop.

## 2026-12-12 — Fixed Compatibility double-darkening in cover clutter, cave formations and stone roads by routing all shaders through colour_space.gdshaderinc.

## 2026-12-12 — The 0.2.0 release notes add what pkg28 and pkg29 brought: place sounds, notices, offline characters, real models first and the east temple.

## 2026-12-12 — A cave mouth above a valley's river stands on its path with a foot of rock, no longer hanging over the valley

## 2026-12-12 — The lid over a way down lies on sloping land along its whole edge, never standing over it downhill

## 2026-12-12 — way_placement_smoke checks the way rules (linked ends at one point, stacked ways up, plate openings clear of standing spots) instead of one bake's rooms

## 2026-12-12 — A way over the ground now points at the room it leads to where the two rooms' land plates are centred off their line.

## 2026-12-12 — A house drawn smaller than its cell draws its stairs at its size, under its roof; ruined catacomb ways down sit on the land again

## 2026-12-11 — The variation test checks the map as the game draws it.

## 2026-12-11 — Fields, forests, hills, marshes, shores and towns have their own occasional sounds: birds, sheep, a crow, gulls, a far dog, crickets at night.

## 2026-12-11 — The containers test runs again on every map gate.

## 2026-12-11 — A runaway test is stopped with all its processes, even one that forks while it is being stopped.

## 2026-12-11 — A test run no longer leaks the camera's label sizes from one test into the next.

## 2026-12-11 — Door openings stay clear of low tufts and stones from the sides beside them.

## 2026-12-11 — The room panel shows the room MUME describes (its name, description, exits, people and things) even where the map cannot place the character.

## 2026-12-11 — The Halls of Mandos, where a dead character wakes, is a room of the map now, with the other rooms MUME puts a character in that no way leads to.

## 2026-12-11 — Trees, rocks and tall plants no longer stand on a room's paths, doors or open walking area at any graphics preset.

## 2026-12-11 — Play offline has its own characters, which may be nameless, made by a wizard that picks templates or imports another character's config

## 2026-12-11 — The prop rules are tested again on every map gate.

## 2026-12-11 — The lighting test runs again on every map gate.

## 2026-12-11 — Houses, towers, gates and cave entrances around you load and appear first when the map draws, in their real models instead of boxes

## 2026-12-11 — Selecting a character now brings up its info at once, and the info dialog is wider with the creature's facts as a table and ratings as tiles.

## 2026-12-11 — Seven map tests check the baked world the game draws instead of an unbaked copy.

## 2026-12-11 — A death, a lost or gained level and lost experience now show in the notices at the lower right, with the time in their tooltip.

## 2026-12-11 — Windows and panels made but never shown no longer leave their parts behind when they are freed.

## 2026-12-11 — Ctrl+T now switches back from the transcript too.

## 2026-12-11 — The instance cache test counts nodes once the sides are built; dropped piles no longer read a freed room

## 2026-12-11 — Door leaves now fit their openings everywhere; the check allows none.

## 2026-12-11 — The 0.2.0 release notes name what landed since 12-08: faster loading, smoother walking, fight and step sounds, the Fornost freeze.

## 2026-12-11 — The auto-examine no longer repeats a mob it or you looked at in the last week, even when MUME did not answer or renamed it.

## 2026-12-11 — In first person on a horse the view rides in the saddle; the horse no longer runs ahead of you.

## 2026-12-11 — The inventory window shows a dragged item on its new place at once, settles it when MUME answers and puts it back when MUME refuses; a mob handing a gift back shows at once.

## 2026-12-11 — The hover card over figures shows again.

## 2026-12-11 — A partly lit room no longer leaves the body behind: the position sync tracks it from the move and the room's name and exits.

## 2026-12-11 — The stairs and ladders between a bridge and the river under it stand beside the deck again.

## 2026-12-11 — A door in a rock face no longer stands a flying black square in front of the cliff.

## 2026-12-11 — Transcript mode (Ctrl+T, #mode transcript): a full-screen transcript for fights, the world not drawn under it

## 2026-12-11 — The room you stand in now finishes first, walls, trees and props, before rooms further out; the land under you appears at once at the start instead of seconds later.

## 2026-12-11 — On the Laptop and Minimum presets the game keeps fewer rooms built (at most 3 GB and 2 GB), so a laptop swaps less; the start holds a little less memory.

## 2026-12-11 — Stairs and ladders up to a room drawn over part of the room below now stand under that room, and the way down above them stands at the top of the same flight.

## 2026-12-11 — The far land is mipmapped: distant land no longer shimmers.

## 2026-12-10 — The status board refreshes without moving the page or closing opened rows.

## 2026-12-10 — The status board shows the seven groups of unfinished topics again.

## 2026-12-10 — A failed release bake is kept and resumes at its failed step

(release.sh --resume=DIR [--from=TAG]; land_package.sh --resume continues
the package's kept bake; refused, naming the step, when earlier code changed).

## 2026-12-10 — The far land ships with the game (baked far levels); the land shader fits 16 textures on every renderer.

## 2026-12-10 — The HUD's action buttons, fight line and log redraw only when what they show changes, which takes several milliseconds off every frame.

## 2026-12-10 — The game's link to MUME now reads and answers MUME on its own thread, so a slow or frozen frame no longer stalls the network or typed commands, and new output reaches the Log first thing in the next frame.

## 2026-12-10 — Rooms near you are built in small pieces spread over frames, your own room first, so walking stays smooth while the world fills in; the distant map stands in for a room until its walls are up.

## 2026-12-10 — The Laptop and Minimum presets draw less as the view zooms out: small props drop out by their size on screen, no extra trees are added far off, trees turn simple sooner and less ground cover is laid.

## 2026-12-10 — Weak laptops draw less around you: on the laptop and minimum presets the window of fully built rooms is 5 cells, filled nearest first, and the forest and side fillers reach only as far as DrawReach allows; beyond the window a far ring of simple shapes stands in for distant rooms, so the horizon stays without their full cost.

## 2026-12-10 — The game loads much faster and needs about 3.5 GB less memory: the baked room and edge tables are read one row at a time instead of held whole (load stage 38.6 s to 5.1 s, memory after a load 9.1 GB to 5.6 GB on the test machine).

## 2026-12-10 — The game reads the baked layout from a row file: ground records one room at a time, no whole-map tree at load.

## 2026-12-10 — Ways up and down stand inside their rooms again, yard gates fit their openings and paths past a corner lie on the ground.

## 2026-12-10 — The houses check no longer takes a town's wall for a building's kit wall.

## 2026-12-10 — The guide's pages are rewritten: what Indemma is, the three views, walking and the keypad, the keys and the quick action bar, prompting keys, #action making buttons, the stat corner, inventory by dragging. The room card no longer lists a mount someone else rides.

## 2026-12-10 — Tests that compared the baked world with rules the game no longer runs now read the baked records.

## 2026-12-10 — Dispel evil cries out: a short choir in a chapel.

## 2026-12-10 — The tests that lay the map out several times free each world before the next, and test processes give freed memory back to the system.

## 2026-12-10 — Map tests that only read the laid-out world share one per test process instead of laying the map out each (about 70 s a test).

## 2026-12-10 — Meshes the game builds keep their data where it is needed, so building rooms reads nothing back from the graphics card.

## 2026-12-10 — A start that died comes up safer for the stage it died in and says which; the land bake stays off after two failed tries.

## 2026-12-10 — The launcher picks a first start's renderer and preset from a table of graphics cards and memory.

## 2026-12-10 — Every model mesh gets its levels of detail in one place; mirrored wall pieces and hedges have them for the first time.

## 2026-12-10 — The client measures its own delay from input to send and from game output to screen; a command no longer waits a frame or a round trip before it leaves.

## 2026-12-10 — Sounds: a bow shot for shooting, a heavier bash, mob cries tidied after listening

## 2026-12-10 — A new player's config is one core file with Mr. Azazello's whole setup in explained sections, and a keys file for a warrior and for a mage.

## 2026-12-10 — Duke's reading aids and notices (herb, key and spell names, spells wearing off, poisons) are an optional config file, switched on with #include duke.

## 2026-12-10 — A new player's config starts as Mr. Azazello's own setup, in short explained sections, with keys for warrior, mage, healer, scout, ranger, shaman and troll.

## 2026-12-10 — An action can now put a named button on the quick action bar over the cells with #quick (for example #quick -for 30 Group Gandalf=group Gandalf), and #unquick takes it away.

## 2026-12-10 — A start after a crash comes up on safer settings for the stage that stopped and says which (FEAT.565, FIX.1002)

## 2026-12-10 — The launcher picks the first start's renderer and graphics preset from a rough hardware table (FEAT.573)

## 2026-12-10 — Some spells touch the whole sound for a moment: black breath lowers music and ambience, darkness dulls the highs, hold brings a short hush.

## 2026-12-10 — Mobs cry out by their kind when they attack, are hit and die (undead, wolves, bears, orcs, trolls, rats, bats, insects, people), and skills sound: bash, backstab, rescue, flee, bows and crossbows made ready.

## 2026-12-10 — Places sound of what they are: streets, inns, shops, smithies, kitchens, camp fires, temples, prisons, dens and hives have their own ambience over the land's, heard faintly from next door.

## 2026-12-10 — Your aliases, keys, variables, buttons and actions now live in one config folder: core.txt for all your characters and one file per character, moved there from the old files on first start with a backup of each.

## 2026-12-10 — The ground beside rooms built in detail no longer lags behind the walk when the land is drawn from its bake.

## 2026-12-10 — Logging in to MUME always plays that character's profile, made from MUME's data where there is none; MUME's race, side and class override an offline profile

## 2026-12-10 — A profile has one name, the MUME character's; Start-up details show above the start window and to its right; the guide's dots turn pages

## 2026-12-09 — Saving finds, unread lines, shader records and model caches no longer writes files on the main thread, and zone music from an outside folder is read in the background.

## 2026-12-09 — Walls turn see-through only where they stand between the camera and the figure, and a miniature's walls no longer ghost all at once when the camera is close.

## 2026-12-09 — The acceptance page shows a room for every ticket whose record names its picture rooms (30 tickets had none).
