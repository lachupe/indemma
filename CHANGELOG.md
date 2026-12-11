# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-09 — Interface sounds: clicks, windows opening and closing, pages and alerts, with their own switch.

## 2026-12-09 — Places stacked three storeys in one cell (the fortress and four houses) are entered as instances.

## 2026-12-09 — A door in a timber wall stands in the timber gate, not in a stone arch.

## 2026-12-09 — Under a bridge you swim in the river, not in the road above.

## 2026-12-09 — The ground under a place's model is the land around it, not a flat dark square.

## 2026-12-09 — No wall is drawn across an open way out of a town or a small place.

## 2026-12-09 — A way up or down has one arrow; a way out of a river carries its arrow on the bank; a pier's way down into the water is a ladder.

## 2026-12-09 — Cave openings no longer tear at their lip, and a cave's doors and frames stand in an opening of their own width.

## 2026-12-09 — Secret and odd doors (rootdoor, stickywebs, boulders, field gates) look as they are named, fit their opening and open when the exit opens; a door is seen from both of its rooms.

## 2026-12-09 — A neighbour house is no longer drawn as its model and as kit walls at once.

## 2026-12-09 — A building's walls are one kit and one colour, and a side between two rooms is one wall, not two back to back.

## 2026-12-09 — Three palettes for the windows and the HUD: Westmarch (the new default), Imladris and Gondor, chosen from preview cards in Settings › Interface and in the guide. Claude and Classic are gone; a saved choice of either becomes Westmarch.

## 2026-12-09 — The big cave systems and ruined cities now sound alike all through: what is heard throughout the Troll Caves, Fornost or the Dwarven Halls reaches every room of them.

## 2026-12-09 — Many more rooms now sound of what their words and their neighbours describe: streams and rapids, wind on exposed hills, birds and insects in the woods, echoes through whole cave systems, wolves where they howl, voices and forges in towns.

## 2026-12-09 — Bake: the edge step runs in Python room by room, and the game reads only baked records

## 2026-12-09 — Rivers and streams sound like running water now, not like the sea.

## 2026-12-09 — The game no longer stalls every five seconds while connected (the ping was a whole process start); no font asks the system for a glyph any more.

## 2026-12-09 — Text never waits for the system's fonts any more (part of the Fornost gate freeze).

## 2026-12-09 — The game no longer starts a ping process while connected: no more stutter or music dropouts every five seconds.

## 2026-12-09 — The game no longer stutters every five seconds while connected (the link-quality ping).

## 2026-12-09 — Halls, caves, streets and forests give fights, spells and footsteps their own echo.

## 2026-12-09 — The unused TinTin++ reader is removed from the client.

## 2026-12-09 — Footsteps by the ground, hooves when riding, wading and swimming sounds.

## 2026-12-09 — Fights, spells and casting have sounds; your character cries out when hit.

## 2026-12-09 — The client's config levels are system, core and character (ADR 0305).

## 2026-12-09 — The client design now has gags as Log level 0 and configs as system, core, player and character files (ADR 0304).

## 2026-12-09 — Fight sounds remade after the first listen: real sword clashes and shield blocks, heavier blows, a breaking sound for a hit that shatters, and a sound for a group tell

## 2026-12-09 — Fights now sound: swings, hits, parries, blocks and dodges from where they happen, damage on you, and a ping for a tell while you are idle

## 2026-12-09 — The built-in client keeps powwow syntax; its design for configs, templates, slots and one line engine is written (ADR 0302).

## 2026-12-09 — The land drawn from the pre-drawn textures uses a smaller shader of its own, which no longer contains the ground cover and road decisions the pre-drawing already made.

## 2026-12-09 — Spell sound moments now say the spell's group and the caster's voice (elven, west, orc, black, fell, plain)

## 2026-12-09 — Bug hunt, client fixes (FIX.1011, FIX.1009, FIX.1007)

- The freeze on entering Fornost's gate room is fixed: a door button whose colour two rules kept rewriting looped forever.
- A fresh install no longer lets you log in while the first shader compile is unfinished (the empty world); a start that was killed no longer counts as warmed up.
- The Mobs panel no longer calls a model made for a mob a hand's choice.
- Tests: a broken or runaway test ends in seconds, tests no longer share one user folder, and a busy test machine no longer fails a gate.

## 2026-12-09 — Tickets for the empty world during the first shader compile, and for music that stutters.

## 2026-12-08 — Walls, towers and city walls no longer come out plain white when their models finish loading after the place is drawn.

## 2026-12-08 — Walking and discovering rooms no longer redraws the whole land round the camera: only the part a change reaches is drawn again, nearest first.

## 2026-12-08 — The acceptance round's verdicts are applied, and 44 new reports are packed for debugging.

## 2026-12-08 — A ticket for gates that fail only because the test machine is busy.

## 2026-12-08 — The white-walls regression ticket has its second place, Tharbad's south gate.

## 2026-12-08 — Two tickets: far walls lit white in the Blue Mountains halls, and the profile list's Role column.

## 2026-12-08 — Fourteen landed fixes wait for the user's acceptance without pictures.

## 2026-12-08 — The 0.2.0 notes no longer promise more for older Macs than was tested.

## 2026-12-08 — Old GPUs is listed among the unfinished topics, with its hand-over.

## 2026-12-08 — The 0.2.0 thank-you says what really happened.

## 2026-12-08 — The launcher's What's new text no longer breaks its sentences in the middle.

## 2026-12-08 — A ticket asks for city and special-place ambience in the sound system.

## 2026-12-08 — The 0.2.0 release has its What's new text for players.

## 2026-12-08 — Each release can now carry a plain-words "What's new" that the launcher shows while it updates (FEAT.558)

## 2026-12-08 — The shader warm-up at start compiles only the shaders the first view needs; the rest follow while you play.

## 2026-12-08 — The launcher has a Graphics panel: pick the preset and the start settings before Play; it is pre-selected for your graphics card and opens by itself after a start that did not finish.

## 2026-12-08 — The launcher has a Graphics panel: pick the preset and the start settings before Play; it is pre-selected for your graphics card and opens by itself after a start that did not finish.

## 2026-12-08 — The launcher has a Graphics panel: pick the preset and the start settings before Play; it is pre-selected for your graphics card and opens by itself after a start that did not finish.

## 2026-12-08 — The launcher has a Graphics panel: pick the preset and the start settings before Play; it is pre-selected for your graphics card and opens by itself after a start that did not finish.

## 2026-12-08 — The far land is now drawn from the same pre-drawn textures as the land near the character, built a little at a time so no frame waits on it.

## 2026-12-08 — The launcher has a Graphics panel: pick the preset and the start settings before Play; it is pre-selected for your graphics card and opens by itself after a start that did not finish.

## 2026-12-08 — Assigned the orphan piece-store cleanup ticket its backlog number.

## 2026-12-08 — Filed a P3 follow-up to drop piece-store kinds no current step owns.

## 2026-12-08 — Prepared the remaining model and entrance proof lists and noted the existing instance-cache proof.

## 2026-12-08 — Drafted the listening and performance acceptance checks in their six ticket records.

## 2026-12-08 — Recorded the full edges parity comparison and its timing limits.

## 2026-12-08 — Closed the stale PERF.57 map-tier pooling record after package nb1207j.

## 2026-12-08 — Tickets no picture can judge (sound, performance, feel) reach the acceptance page on the user's word, with their question and no pictures (FEAT.557)

## 2026-12-08 — Caves now drip and, now and then, rocks fall in the distance, and dark forests creak, each from its own direction over a quieter, steadier background.

## 2026-12-08 — Caves now drip and, now and then, rocks fall in the distance, and dark forests creak, each from its own direction over a quieter, steadier background.

## 2026-12-08 — Caves now drip and, now and then, rocks fall in the distance, and dark forests creak, each from its own direction over a quieter, steadier background.

## 2026-12-08 — frame_cost_probe reads the land bake's stamps through public calls (FIX.996)

## 2026-12-08 — FIX.996's hand-off records the land bake's final proof run on the test laptop

## 2026-12-08 — The land bake matches each GPU time to its own pass even when a time is lost (FIX.996)

## 2026-12-08 — The land bake reads its GPU times once every drawn frame, so none is lost or given to the wrong pass (FIX.996)

## 2026-12-08 — The land bake keeps baking at its smallest tile where the driver gives no GPU time, instead of turning itself off (FIX.996)

## 2026-12-08 — FIX.996's hand-off records the land bake's measured GPU time a pass and fill time on the test laptop

## 2026-12-08 — The land bake's all-baked line gives how long the fill took (FIX.996)

## 2026-12-08 — The land bake's unit of work is 64 texels, its tiles 64, 128 or 256 texels chosen from the measured GPU time (FIX.996)

## 2026-12-08 — frame_cost_probe no longer waits out its cap when the land bake stopped itself (FIX.996)

## 2026-12-08 — The land bake matches each GPU time to the frame its pass was drawn in, and predicts a coarse level's cost from the vertices it draws (FIX.996)

## 2026-12-08 — The land bake reads its GPU times from the engine's captured timestamps, which work for viewports drawn once (FIX.996)

## 2026-12-08 — The land bake's log line says how many frames late its GPU times arrive (FIX.996)

## 2026-12-08 — frame_cost_probe's FC bake line prints the land bake's GPU ms a pass by level (FIX.996)

## 2026-12-08 — The land bake stops on a slow GPU only after two slow passes in a row (or one past 1 s), and draws a tile's three passes in one frame where they fit 4 ms (FIX.996)

## 2026-12-08 — The land bake draws one pass a frame, starts with a small calibration tile, measures each pass's GPU time and turns itself off with a message past 250 ms (FIX.996, the Mac's GPU timeout)

## 2026-12-08 — After a start that crashed, the game now comes up on safer graphics settings the next time, one step at a time, and says so.

## 2026-12-08 — The game starts on the lowest settings on an AMD Radeon Pro 5300M Mac, and a Minimum preset joins Game > Graphics.

## 2026-12-08 — An edit to a room's hand readings that does not change any height, such as a floor material, no longer makes the bake solve every region's room heights again.

## 2026-12-08 — FIX.987: the dry run on main's world (10 ledges drawn again, every ground ladder on the land) recorded

## 2026-12-08 — Ledges up cliff faces are drawn again where their notch survives on the final land (10 today); every other ground ladder stands on the ground (FIX.987, FIX.533)

## 2026-12-08 — The land's built groups (towns, caves) and room heights no longer depend on Python's hash order (FIX.984)

## 2026-12-08 — The rule that no shader declares more than 16 texture inputs is now decided (ADR 0293).

## 2026-12-08 — test_quick_gate is split into three Python modules that run in parallel in the gate (the slowest 116 s, was 225-280 s), so it stops timing out at 300 s under load.

## 2026-12-08 — The game now logs, once at start, which graphics adapter the engine opened, its driver and limits, and which adapter the renderer choice judged.

## 2026-12-08 — A gate test counts every shader's texture inputs and keeps each under 16 on both renderer families, except the land's, whose counts may only fall.

## 2026-12-08 — Two decisions recorded: the lowest supported machine is the Intel MacBook Pro with a Radeon Pro 5300M (ADR 0292), and no shader declares more than 16 texture inputs on any renderer (ADR 0293).

## 2026-12-08 — Filed FEAT.557 (an ask-user route for sound and performance tickets) and recorded the user's answers on secret covers and the sound curve.

## 2026-12-08 — FIX.996 notes that the Mac input problem may be the held pointer, and the user's lowest bar for graphics hardware.

## 2026-12-08 — Three new fixes filed from the stair pictures: broken ground at room 113197, what an unfound secret way shows, a floating frame at room 10037.

## 2026-12-08 — FIX.996 and FEAT.556 now carry the Mac crash evidence, the commands and the next tests.

## 2026-12-08 — FEAT.556 filed: a Minimum graphics preset for old and fragile GPUs, applied before the first start.

## 2026-12-08 — FIX.996 records the macOS settings that ran (Mobile, warm-up off, land detail off) and corrects earlier findings.

## 2026-12-07 — FIX.969 records why no stair showed in the pictures: hidden ways down with a cover, one possibly buried by the land.
