# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-19 — Agents have a new skill for drawing player body pictures for Tripo (proportions and five open fingers checked before any credit) and the steps for making bodies through the Tripo Studio MCP.

## 2026-12-19 — Mountain, cavern, and carved-rock room floors now render with crisp fractured rock plates, grain, and surface relief instead of a washed-out blur, including on the Laptop preset.

## 2026-12-19 — Entering the world for the first time no longer freezes while building the ground mask or loading culture floor textures

## 2026-12-19 — Floor props and littered clutter in cave rooms now place across the real cave floor instead of being blocked by the cave play zone, and every asked prop reports an explicit drawn, partial, or dropped fate via tools/props_drawn.py.

## 2026-12-19 — Travelling across multiple areas no longer stalls or logs shader instance buffer errors.

## 2026-12-19 — Players and mobs now walk in and out briskly (under a second) and spamming in/out no longer leaves a duplicate figure walking away

## 2026-12-19 — Opening a room's details right after a map loads no longer stops with a script error.

## 2026-12-19 — Keys follow one rule now: a plain letter acts (T tell, R reply, G group tell, N narrate), Alt with a letter is its alternative, and Ctrl with a letter sets something (Ctrl+T target, Ctrl+D door, Ctrl+W wimpy, Ctrl+M mood, Ctrl+L switches the world, the log and the full transcript). #tellto and #reply are gone: the tell keys are ordinary #prompt bindings over the new $tell and $tellers, and your own files are rewritten once.

## 2026-12-19 — Entering an instance now draws its walls with its floor, instead of a bare floor for many seconds after starting the game.

## 2026-12-19 — Entering an instance now draws its walls with its floor, instead of a bare floor for many seconds after starting the game.

## 2026-12-19 — Landings refuse a ticket branch that does not name its ticket in a Fixes: or Root: trailer, and scratch test runs no longer post to the live status board.

## 2026-12-19 — Ceilings across open indoor doorways now match scale, size, alignment, and floor height before running on as one, closing seams in halls like the Hall of Lore.

## 2026-12-19 — Deduplicate the water-bed floor set across Python tools and bake rules.

## 2026-12-19 — Sound settings page now shares the engine's sound catalogue, bed stingers cache settings across frames, and voiced mobs reach kind-level heavy hurt cries before falling back to boosted cries.

## 2026-12-19 — Multi-storey buildings no longer poke through upper floors or hide your character beneath upper storeys.

## 2026-12-19 — Fixed flickering ground west of End of the Path and under other standalone portal buildings whose footprint is drawn by the world terrain.

## 2026-12-19 — Rock floors now show carved rock texture and relief instead of a washed-out blur, and outdoor land keeps ground texture detail even when live land baking is off or still filling in.

## 2026-12-19 — Fix room_materials_smoke test setup so floor records are seeded before room views build their shell facts.

## 2026-12-19 — Curtains now hang flush against their wall instead of floating out in the room.

## 2026-12-19 — Domed and vaulted ceilings no longer have a splitting bar down their middle, and dome murals follow the dome's curve without stretching.

## 2026-12-19 — In an instance, clicking a door opens the door instead of the outside map's region, and outside region marks stay hidden there.

## 2026-12-19 — Fixed: in an instance, the door is clicked instead of the outside map's region, whose marks are hidden there.

## 2026-12-19 — Fixed: in an instance a click on a door no longer picks the outside region behind it, and region names and tint are no longer shown there.

## 2026-12-19 — Entering a new zone no longer freezes for the ground mask or a 50 ms arrival budget: you can see, move, read text and run commands at once while the surrounding rooms stream in

## 2026-12-19 — Eliminates periodic minimap re-renders caused by the FPS counter and turns on dynamic resolution scaling for the Laptop preset

## 2026-12-19 — Default keybindings now put doors on F5-F8 and Ctrl/Alt/Shift+Numpad, hit target on F1, and class combat bindings on F2-F4

## 2026-12-19 — Doors on house and smial models and shared two-room doors now keep one consistent open/shut state across room transitions and late model builds instead of appearing or vanishing with the viewer's room.

## 2026-12-19 — Procedural props and bridges can now be prepared ahead of time as shared prefabs, and fire glows, lamp glows, and room windows share their meshes.

## 2026-12-19 — Highlight the current step and show inline short descriptions and hints in the startup details window

## 2026-12-19 — Fixed down exits in outdoor terrain tearing a gap into the ground around the opening

## 2026-12-19 — Fixed the dark translucent polygon sheet covering the ground inside Barazinbar (and Zirakzigil) when entering the carved mountains.

## 2026-12-19 — Keep showing release notes in the launcher after restarting or opening offline

## 2026-12-19 — Fix first-read one-shot playback, shared default music across zones, live OWN_BUS re-routing, and worker read teardown on SoundEngine free

## 2026-12-19 — Added a Group action to player and mob menus.

## 2026-12-19 — Going down ladders and cliff steps now walks smoothly across flat ground and plays a smooth looping climb-down animation on the steep face instead of a reversed ledge-vault loop.

## 2026-12-19 — Sun shadows under Enhanced atmosphere are now smooth and solid on mobs, characters, and street props instead of stippled with dots.

## 2026-12-19 — Your own group tells now appear in the Log, and both incoming and outgoing group tells land in the Communications Group tab.

## 2026-12-19 — Clicking a mob now opens only one window instead of both the small card and the large examine dialog, and the examine dialog's right-side stats table no longer wraps labels vertically.

## 2026-12-19 — Global Reader now spans the full screen height with top and bottom margins and automatically loads unread/recent board posts or the default help entry when opened.

## 2026-12-19 — Lower-right effect notifications now recognize effects and heals cast on you, including the first spell before running stat, refreshes of previously unseen effects, and re-applied spells.

## 2026-12-19 — Group members with numeric labels now show their real name and stats instead of appearing as 'someone' with empty stats.

## 2026-12-19 — Place ambience now requires matching room words for guild and ferry flags, skips neighbour references in room names, and guards room_sounds.json.gz against stale map flags.

## 2026-12-18 — Two new start-up switches in the [performance] section, both off by default: prepare_pieces makes wall pieces, cave formations and door pieces while the loading screen stands, and prepare_cover lays the ground cover on worker threads.

## 2026-12-18 — Two new start-up switches in the [performance] section, both off by default: prepare_pieces makes wall pieces, cave formations and door pieces while the loading screen stands, and prepare_cover lays the ground cover on worker threads (the forest's cover took a third of its former main-thread time).

## 2026-12-18 — Arriving at a new place no longer darkens the screen: you see the place being built and can move at once

## 2026-12-18 — The shader warm-up holds every kind the drawers declare, so a changed mesh format can no longer cause a compile freeze

## 2026-12-18 — A land tile beside the player no longer shows as a black square with colour noise when the game window is in the background while the land bakes.

## 2026-12-18 — Entering a cave no longer freezes for seconds while a missing shader compiles

## 2026-12-18 — An archway written on a wall with no way through now stands in that wall as a blind arch, and the Dark Hallway's arch stands in its south wall instead of free in the hall.

## 2026-12-18 — In a town drawn on its own land, the ground no longer opens under a house whose floor is hidden by its model.

## 2026-12-18 — Archways drawn by the client now stand only where the bake finds wall on both sides of them.

## 2026-12-18 — Archways no longer stand on their own: a way's arch needs wall on both sides, and the free-standing arches in the Mystical Ring, the temple hallway and the Rivendell vale are gone.

## 2026-12-18 — A lone archway no longer stands free in a room; an arch is drawn only in a wall with a way through it.

## 2026-12-18 — A climb up under open sky is drawn as a rock face, never a rope or frame floating in the air; holes "in the ground" no longer make a hole up.

## 2026-12-18 — The start window's Play online and Play offline wait until the world has finished loading

## 2026-12-18 — Test probes stop at once, naming the broken file, when the game's scripts do not compile.

## 2026-12-18 — At start-up a tooltip no longer names things in the scene hidden behind the start screen.

## 2026-12-18 — Sounds, zone music and guide pictures load during Loading instead of on first use.

## 2026-12-18 — The exclusive slot test no longer fails under load.

## 2026-12-18 — The hand-over skill says how to publish the tickets a branch worked on now they live on the ledger branch.

## 2026-12-18 — Your own sounds and music: put files named after a sound id in your sounds folder (Settings > Sound > Open my sounds folder); #audio {reload} reads it again.

## 2026-12-18 — The roof size test checks that each roof sits on its walls, as the game now builds it.

## 2026-12-18 — Walls of rooms drawn above their land no longer block the land's passages beside them.

## 2026-12-18 — the side drawing test follows the bake-chosen side models

## 2026-12-18 — Small rooms drawn a storey over their land now stand their sides on the land.

## 2026-12-18 — Rooms drawn a storey off their land at storey 0 stand on the land under them instead of hanging over it.

## 2026-12-18 — Tower floors and other rooms drawn above the land keep their walls reaching down to the ground instead of hanging in the air.

## 2026-12-18 — The side pieces read the off-land rooms from the side plan instead of working them out again.

## 2026-12-18 — The side pieces split the ways exactly as the side plan did, so a change to which rooms stand off the land can no longer leave a way without a record.

## 2026-12-18 — A Graphics row's choice stays shown at its old look while its shaders compile, with no shared state of its own.

## 2026-12-18 — Creeks and shallows whose words name gravel or sand show that bed through the water.

## 2026-12-18 — Gravel, pebble and shingle floors are drawn as gravel, no longer as rock or sand.

## 2026-12-18 — A secret door found in a house wall shows the house's own door, not a rock face, from either side.

## 2026-12-18 — Flat ground beside a cliff now runs out to the foot of the stair that climbs it.

## 2026-12-18 — the ground over a cave no longer turns to shell rock under a room a storey above it

## 2026-12-18 — A hobbit hole outside the Shire, such as the dim hobbit hole and Bree's hillside homes, is built with the Shire's hobbit look.

## 2026-12-18 — Cave rock in many-storey caves such as Moria now belongs to the right storey, so there are no more holes or stray ground at a cave's walls.

## 2026-12-18 — side fences now follow their place: hobbit farms, elven gardens, ruined yards and plain roads each draw their own fence models

## 2026-12-18 — The bake no longer reports high river banks as rivers flowing uphill

## 2026-12-18 — A cold start compiles every shader it draws before you enter; LET ME IN lets you in early while the rest compile.

## 2026-12-18 — River banks are no longer cut down to the river in the height solve

## 2026-12-18 — The river's downhill guarantee now covers only the channel, not banks or bridge decks

## 2026-12-18 — Rooms inside tree trunks are now read as lying or standing trunks with their axis (nothing drawn yet).

## 2026-12-18 — A Minimum start compiles fewer shaders before the first view.

## 2026-12-18 — The fact registry refuses a forbidden-copy pattern that can never match anything

## 2026-12-18 — The shader warm-up now compiles every shader file the game draws before the world is shown, including lava, mist, ice, exit lines and terrain rings.

## 2026-12-18 — Rooms drawn a storey above or below the land (cellars, tower floors) get their walls on their own floor instead of on the ground

## 2026-12-18 — The shader warm-up no longer keeps a per-machine list; the shipped list drops walk kinds unseen in three walks.

## 2026-12-18 — Caves of limestone, chalk, sandstone, slate and obsidian now look their own, crystal glints in crystal caves, and tunnels worn by water or fallen in take their own shapes.

## 2026-12-18 — House lab town houses draw their own roof ends and some are mono-pitched; gable steps get a soffit.

## 2026-12-18 — House lab roofs can be hipped or half-hipped at free ends.

## 2026-12-18 — Bree house gables now step out over the top storey on joists and brackets.

## 2026-12-18 — House lab: Bree houses turn their gables to the street and their upper storeys step out over it.

## 2026-12-18 — The mouse pointer no longer costs time every frame looking up the room under it while nothing is hovered.

## 2026-12-18 — Ticket records can ask for exact eye, orbit, side, outside and way views in their screenshot checks.

## 2026-12-18 — Ticket pictures can show a room's secret exits found or unfound.

## 2026-12-18 — Ticket pictures can show a room's secret exits found or unfound.

## 2026-12-18 — the asset list no longer counts stairs and slopes the game picks by their row as unused

## 2026-12-18 — asset list counts pieces named only by catalogues as unused

## 2026-12-18 — Birds and insects now fall quiet in rain and follow the seasons, each occasional sound can be switched off in Settings > Sound, more inns and shops sound like one, found from the game's own room flags, kicks thud instead of biting, and hiding and tracking make their own soft sounds.

## 2026-12-18 — The first frame after loading and the first zoom out to the whole map no longer stall while place names and the Zone map are worked out.

## 2026-12-17 — MMapper's tests no longer read or write the user's own MMapper settings

## 2026-12-17 — House kit lab: colonnades with matching pilasters, and murals laid one per wall bay with a centrepiece facing the entrance.

## 2026-12-17 — Model finishing defaults to smooth shading and 1024 px textures

## 2026-12-17 — House lab: every house a little different, or exactly as asked

## 2026-12-17 — House lab: castle keep and curtain wall with battlements, towers and a columned undercroft

## 2026-12-17 — The Lhun coast north of the Grey Havens is a shore again: no sea shows through the rooms along it.

## 2026-12-17 — The Platform over the Fiery Pit is a frail deck over the glowing lava pit

## 2026-12-17 — Skills load on demand by group; typed workers with context packs.

## 2026-12-17 — Releases now ship precompiled shaders for the Mobile renderer too, so weaker machines start faster.

## 2026-12-17 — Board messages go to one session; broadcasts need --alert.

## 2026-12-17 — House lab: high and wide dwarven halls with round, fluted and stone-tree columns

## 2026-12-17 — Elven towers in Valinor and the elven lands draw the new elven tower model

## 2026-12-17 — Gates and archways in built walls no longer stand proud of the wall at their jambs.

## 2026-12-17 — Gates and archways in built walls no longer stand proud of the wall at their jambs.

## 2026-12-17 — Doors in carved doorways (dwarven halls and others) now close inside the doorway instead of standing just in front of it.

## 2026-12-17 — The Minimum graphics preset now compiles its shaders at the start, so play no longer freezes while they compile.

## 2026-12-17 — Bodies of mobs are read only by the loading step, and any model read after Play is reported.

## 2026-12-17 — Caras Galadhon's wall walks carry their green turf crest instead of a grey stone kerb.

## 2026-12-17 — Ladders and climbs the room text names are drawn as ladders and climbs, standing free where nothing holds them.

## 2026-12-17 — Cave ways on open flat land now sit in a rounded natural hill instead of a small rock; the small rock, where it stays, is bigger.

## 2026-12-17 — A bake step with forked workers no longer fails when it reads a code record a worker is still writing.

## 2026-12-17 — Inside walls of a miniature under a building model (the Bree gate tower, the decaying tower) no longer show from the street; they appear when you walk in.

## 2026-12-17 — The walls inside the Prancing Pony and the Bree gate tower no longer stand round the building from the street; they show once you walk in.

## 2026-12-17 — The kit-folder ratchet no longer counts the generated list of placed models.

## 2026-12-17 — Rooms of an inn or house that say nothing of their floor now share the floor their building states, so the Prancing Pony's rooms no longer differ.

## 2026-12-17 — Caves whose words name granite, marble or basalt draw in that stone; basalt caves stand in hexagonal columns.

## 2026-12-17 — The status board's landing rows say what each job does, for which ticket, by whom and how long; ticket ids open a ticket page.

## 2026-12-17 — A house's roof now sits on its walls, with no gap or board band, also over a house with a way up.

## 2026-12-16 — Every model is loaded before you enter the world, so walls and models no longer appear late.

## 2026-12-16 — Walls and models now load with the room on a cold start; every placed model is preloaded at start and kept.

## 2026-12-16 — The cave shell's kept tasks now read back in any worktree with the same files, instead of rebuilding them in every new package or preview folder.

## 2026-12-16 — An opened door now swings open on its hinge instead of disappearing.

## 2026-12-16 — The minimap probe starts by a room's server key; main's room-key test is green again.

## 2026-12-16 — ADR 0405 records that board-started Claude workers run with a shell.

## 2026-12-16 — The Loading topic is planned: models and rooms caches of 4-8 GB, preload every placed model at start

## 2026-12-16 — Removed the half-timbered facade layer that was drawn onto town walls across the map (a second wall over the real one).

## 2026-12-16 — The bake binds hand-set sea, open-water and play-zone rooms by their stable room keys, so they hold on every map of the same lineage.

## 2026-12-16 — The cave mouth north of Perilous Path stands on its path with a foot of rock instead of floating over the valley.

## 2026-12-16 — A hand side line on a land room's face crossed by a way from a local space (12379 north) is laid; the way is drawn as its marker.

## 2026-12-16 — Rivers no longer run uphill where a re-solved area or a canyon raised a room downstream, and the bake's floor check lists any river room a later step raised above the room upstream.

## 2026-12-16 — The Prancing Pony's five rooms stand in Bree at full size; the inn model and its miniature are gone.

## 2026-12-16 — Four rooms near Bywater and the hidden trail stand where the later hand edits put them.

## 2026-12-16 — Board updates no longer wait for a bake; jobs survive a board restart.

## 2026-12-16 — The bake no longer fails when it moves portals or builds the room-facts fixture; both read the doors of the whole map.

## 2026-12-16 — The Ruined Bridge on the Great Causeway is drawn by the same dwarven span model as the rest of the causeway again.
