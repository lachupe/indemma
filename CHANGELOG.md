# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-20 — Global Reader now stays inside the free HUD region below the top bar and above the bottom action/stats bars while filling its vertical height.

## 2026-12-20 — Update props_smoke for merged PropPrefabs meshes and restore bridge under-clearance for rooms 5549, 12156, and 12637.

## 2026-12-20 — Multi-storey winding stairwell columns keep an open collar instead of capping the round shaft.

## 2026-12-20 — The orc outpost tower east of Smelly Plains (9096) now stands as a full-room stone watchtower with a normal entrance instead of a small hut with a rough stone gate slab.

## 2026-12-20 — Remove the extra cliff layer at Among the Ruins (5705) and lay the temple footprint to its north at the same hill height

## 2026-12-20 — Outdoor rocks, boulders, pebbles, grass tufts, wooden chests, mine timbering, pickaxes, and six fallback weapon classes now use Indemma's own models instead of Kenney and Quaternius kit assets.

## 2026-12-20 — Coach reading props are no longer dropped as unverified before deduplicating with frozen contents.

## 2026-12-20 — People on a bridge drawn by a model stand on its roadway, between its parapets and on the level of its arch, and a crowd too big for a small floor stands closer and then shrinks together, the player too, down to three quarters of its size.

## 2026-12-20 — Stacked fortress towers draw as a tower entrance instead of a freestanding gate arch.

## 2026-12-20 — Wrecked and unhitched wagons now appear as carts without a standing horse in front of them.

## 2026-12-20 — Chasm trail ledges stay open to the chasm along the whole side instead of closing behind rock walls with rare windows.

## 2026-12-20 — The farmhouse at In a Farm now stands at full size, and the Tharbad stable is squeezed south onto Black Moon Street instead of floating over the Greyflood.

## 2026-12-20 — Down exits into winding stairwells now render with a round floor opening, cylindrical shaft, and curved rim matching the spiral stairwell below.

## 2026-12-20 — A model's catalogue edit no longer makes the world bake and its follow-up step bake again unless they read that model.

## 2026-12-20 — Roofed rooms whose raw map terrain is cavern or tunnel (such as the kitchen and sleeping quarters of the hunter's hut) are now drawn as built rooms matching their building instead of rock caves.

## 2026-12-20 — Tree canopies of elevated platform rooms no longer hang over the ground rooms below them.

## 2026-12-20 — Outside Lórien, a lone room up a tree, such as the one over the long grass by Sandy Ground, is now one tree with a platform in its branches from outside instead of a flat leafy platform floating in the air; climbing up shows the platform.

## 2026-12-20 — Model loading: the town hall model now loads in test worktrees instead of its stand-in shape, and the asset list's stair and building pickers are checked against the game's own rules.

## 2026-12-20 — Hobbiton's Small Street hobbit holes and pet store now open as three clean interior instances, and Moria's Chamber of Mazarbul is restored to normal room size.

## 2026-12-20 — Props and room dressing no longer stand in unfound secret doorways or shift when a secret exit is found.

## 2026-12-20 — Cave rock, collapse and crystal detection now matches surrounding, native and floor rock wording, skips crumbly and sturdy-section false collapses, and handles glass-like crystals and crystal ice.

## 2026-12-20 — Fixed land_package.sh aborting merges when git rerere.autoupdate is enabled.

## 2026-12-20 — Fixed a crash in tools/status.py board when a landed event uses sha instead of landed.

## 2026-12-20 — The picture you can add to a map request now shows your whole screen as you saw it, windows, chat and log text included, so reports about the HUD show the problem.

## 2026-12-20 — Added tools/ext_review.py to pack review bundles with pinned GitHub links for third-party reviewers and ingest marked review downloads into advisory reports or user-confirmed ticket reviews.

## 2026-12-20 — Added tests covering untrailed errors, non-conflict merge failures, and full remote ref normalization in tools/land_package.sh.

## 2026-12-20 — tools/land_package.sh now strips leading origin/ prefixes from branch names and fails fast before baking if a requested branch does not exist, errors during merge/trailer checks, or conflicts on --resume.

## 2026-12-20 — Distant ground past a harbour or coastal instance now keeps land where the border is land instead of turning the whole side into open sea.

## 2026-12-20 — Model far levels and nature, town, and cave kit meshes now build on a worker during Loading instead of on the main thread during play.

## 2026-12-20 — The bake recipe and import contract tests run in about half the time and no longer hit the test time limit.

## 2026-12-20 — A ninth player body is remade: the hardened elf defensive warrior.

## 2026-12-20 — Settings > Log and Transcript has "Stat in the transcript": untick it to leave a typed stat reply out of the transcript (the character sheet has it); kept per character.

## 2026-12-20 — Room Info can now be dragged as wide as the free space beside the minimap instead of stopping at 45% of the screen; its default width is unchanged.

## 2026-12-20 — Game windows can now be moved by their title and resized from their right edge, bottom edge or corner, and they open where you left them the next time you start; double-click a window's free background to put it back.

## 2026-12-20 — Eight more player bodies are remade with proper proportions and full hands: a thief, two warrior-mages, two Black Numenorean mages, two dwarf women and a zaugurz woman.

## 2026-12-20 — A finished board worker run frees its ticket for queueing again, and a board store that fails at the end of a run no longer leaves the run stuck as running.

## 2026-12-20 — Keep stone roof decks aligned with their parapets on stepped multi-storey stone buildings.

## 2026-12-20 — Faster startup by building rarely opened HUD windows only when first opened

## 2026-12-20 — A board worker run that ended without changes, or was marked reviewed, no longer keeps its ticket assigned, so the ticket can be queued again.

## 2026-12-20 — The group's leader is now known from MUME's own group sentences, and the haste, second wind, heightened senses and dark aura after-effects show as effects of their own when the first one ends.

## 2026-12-20 — Stone-roofed temples, towers, and fortresses now display stone parapet roofs with their domes instead of normal village house roofs.

## 2026-12-20 — All start-up performance preparation options are now enabled by default and can be toggled under Performance options in the launcher's Graphics settings

## 2026-12-20 — Replace dynamic Python gate picker with fixed quick (tests/quick_tests.txt) and land (tests/land_tests.txt) test lists

## 2026-12-19 — The status board's event logs no longer collect git conflict markers, and a damaged line no longer stops the waiter.

## 2026-12-19 — Track, locate and scout replies now go to their own window beside the Log instead of filling the Log; it stays under tells and other pop-ups. Board and news texts are left out of the transcript by default, and the transcript settings are kept per character.

## 2026-12-19 — The Communications window's channels are now on/off chips: show several at once, All brings every channel back, the choice is kept per character, and each chip is a #comms command you can bind to a key.

## 2026-12-19 — The Communications window's channels are now on/off chips: show several at once, All brings every channel back, the choice is kept per character, and each chip is a #comms command you can bind to a key.

## 2026-12-19 — The Communications window's channels are now on/off chips: show several at once, All brings every channel back, the choice is kept per character, and each chip is a #comms command you can bind to a key.

## 2026-12-19 — In the Communications window a click on a name now shows your own tells to that player too, and the tales and songs switches send MUME's listen commands.

## 2026-12-19 — Ticket stage moves no longer fail for tickets that name a shared plan under docs/plan.

## 2026-12-19 — The status board marks each handed-over branch needs bake, full bake (maybe), docs only or runtime code only, and lists the ones that need a bake apart with their bake window.

## 2026-12-19 — Fifteen player bodies are new: ten remade with full-length arms and hands that open and close, and five new characters to pick - a half-elf man and woman, a Beorning man and woman, and a Rider of Rohan.

## 2026-12-19 — Coordinator runs now use cheaper models on medium effort (Sonnet for Claude, Gemini Helium for Antigravity, GPT-6.2-Sol for Codex).

## 2026-12-19 — Interrupted record syncs that left unpublished edits aside are now reported by every status command, and a test keeps the hidden LET ME IN button hidden.

## 2026-12-19 — After map requests or finds could not be sent, the log now says how many went once the project answers again.

## 2026-12-19 — Down ways drawn as a floor opening now say where the traveller arrives, and the yard-gate door check measures a yard face against its own gate.

## 2026-12-19 — Front stairs in realised spaces no longer lean against neighbouring rooms of their own space as if they were another frame's exterior front.

## 2026-12-19 — A kit gate or blind arch now stands only when wall modules stand on both its sides, removing lone doorway arches on narrow stretches.

## 2026-12-19 — Low rock borders such as Rocky Crag's eastern edge now place properly between open city tiles instead of being left unlaid.

## 2026-12-19 — Stone arch, narrow stone, ruined, rotten plank, fallen trunk, elven and spider-web bridges now have real models instead of plain built decks, and cobwebs are thick hanging webs instead of a see-through square.

## 2026-12-19 — The grass of open fields no longer stands in square blocks: tall grass grows across the whole field.

## 2026-12-19 — A secret door in a dry-stone wall or hedge is now closed, until found, by the same wall continued across the doorway, instead of a row of pale upright panels.

## 2026-12-19 — Replace remaining Kenney and Quaternius prop references with existing own models for tents, carts, crates, coffins, altars, urns, pots, columns, banners, and workshop/ruin props

## 2026-12-19 — Slopes in Ost-in-Edhil's narrow temple rooms no longer reach into the next room.

## 2026-12-19 — A trapdoor at the top of a house's stairs no longer hangs over the walls as a plank when you are inside, and the lid of a ruin's way down now lies over the ruin's own opening instead of at its edge.

## 2026-12-19 — Down exits whose ladder or stairs are drawn in the room below now show an opening in the upper room's floor.

## 2026-12-19 — An archway over an open indoor way out now lays its wall and kit arch on both sides of the opening instead of standing nowhere.

## 2026-12-19 — Connected cave shell passages now keep one consistent rock material until room descriptions name a different one.

## 2026-12-19 — Bridge ladders now reach down to the low bank or water clear of rock, align their rungs with the bridge edge, and land climbers on the deck instead of floating beside it.

## 2026-12-19 — A climb face and its shaft rim now match the stone, rock, or timber material named by the room and way instead of always drawing as rough rock.

## 2026-12-19 — Deathtrap exits on open land no longer draw floating stone slabs or ladders across open land; only the warning marker and skull post appear.

## 2026-12-19 — Walkable openings beside steep hills no longer inherit green earth mounds across the way.

## 2026-12-19 — Mixed yard/indoor doors keep the indoor face's own leaf when the outdoor yard face uses a field gate.

## 2026-12-19 — Trees and coarse forest borders no longer grow inside moved rooms like Animal Pen

## 2026-12-19 — Door leaves now match and sit in the opening they close, including cave mouths, boulder doors, and low field walls.

## 2026-12-19 — Doors inside buildings and fortresses entered through an exterior model now show their door leaf in the doorway instead of standing empty.

## 2026-12-19 — Cave rock corners where a cave shell room touches another room on the same level no longer show a stray step of surround rock.

## 2026-12-19 — Move the underwater room below On the Shore of a Lake into its own instance and add the missing small lake beside the shore

## 2026-12-19 — Lower Dum Khazdul room 97310 to match the surrounding level section.

## 2026-12-19 — Multi-room miniatures whose shell model only covers part of their footprint now keep their outer walls visible from the street on the uncovered sides, closing the gap north of Old East Road and south of Sharp Bend in the Cobble Street in Bree.

## 2026-12-19 — Cave crystal clusters no longer appear on the floor of built halls, cities, roads, or indoor rooms such as Felak Barazinkheled.

## 2026-12-19 — Fix the cave shell no longer swallowing timber- or tent-walled indoor rooms such as Bree's East Gate guardhouse and blocking its north door.

## 2026-12-19 — A named house model now fits inside its drawn room.

## 2026-12-19 — Oversized named house models shrink evenly to stay inside their room instead of poking out past the doorway.

## 2026-12-19 — Named house models keep their proportions under a lid drawn smaller than its cell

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
