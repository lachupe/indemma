# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-01 — The start window shows Play online and Play offline as two choices with what each does; with MMapper not running, Play offline is the default.

## 2026-12-01 — Log off names its choices for what they do (Disconnect from MUME, Quit and drop equipment); the Game menu's Quit is Exit client; a disconnect says how to get back.

## 2026-12-01 — The miniature walls check no longer counts the closed side where a one-way path arrives as a wall across a way.

## 2026-12-01 — skip

## 2026-12-01 — skip

## 2026-12-01 — skip

## 2026-12-01 — The Troll Warrens draw what their words name: troll sleeping piles, refuse mounds, timber shoring, dangling roots, skull-studded walls, a goo-spilling cauldron, crude stone shelves and a petrified troll.

## 2026-12-01 — The launcher checks signed release manifests, never downgrades on a delta hiccup, resumes broken downloads safely, can go back to the previous release, and has an "Update automatically" switch.

## 2026-12-01 — Fixed: a click on a keeper while another request runs says again what it waits for (FIX.759).

## 2026-12-01 — Changed: the shop's filter comes first and asking the keeper has its own button; Sell shows how many are ticked and what was offered; Mend and Resize ask before they go, naming the quote; narrow shop windows show each price in one column (FEAT.435).

## 2026-12-01 — House models the waves gave now follow their building's row (tents, tree homes, barns, ruins), and a hand's choice replaces them; the sentry box on the Road to Tharbad stands as a square stone watchtower.

## 2026-12-01 — Wall walks such as the Last Bridge fort's battlements and the Crumbling Battlement now have low crenellated parapets on their outer sides and a knee-high kerb over the courtyard instead of full-height walls.

## 2026-12-01 — The inventory shows the doll or your carried things one at a time when the window is narrow, and its buttons now say what they do and to how many (Wear here, Give 3, Get all 5 from Pouch); the character sheet starts with your name, level and vitals and says which parts are out of date.

## 2026-12-01 — The inventory shows the doll or your carried things one at a time when the window is narrow, and its buttons now say what they do and to how many (Wear here, Give 3, Get all 5 from Pouch); the character sheet starts with your name, level and vitals and says which parts are out of date.

## 2026-12-01 — The acceptance page has a questions section: the user answers the tickets' open questions there

## 2026-12-01 — Open questions for the user stand under one heading in their tickets; FIX.753 and FEAT.447 decided

## 2026-12-01 — A stale light layer can no longer slip onto main: its freshness is tested like the materials layer's.

## 2026-12-01 — Coming out of the Last Bridge Fortress you stand before its gate, which now sits small in the east half of Before the Gate; the east priest's temple stands on its hill, the Falls of Mist drop to their pool, and the Redhorn Pass climbs gently south

## 2026-12-01 — The chasm bottom east of the Emyn-nu-Fuin is closed by its cliff walls, the Old Forest Road's obstruction stands at the road's east end, the Broken Trail climbs west without a scramble, and the camp's gate south of In Front of a Gate is a wooden palisade gate.

## 2026-12-01 — The release build ships a launcher: launcher.x86_64 (launcher.exe) installs or updates the release from its manifest and starts the game, with Play, Retry and Offline start.

## 2026-12-01 — Rooms with a tinted light no longer come out darker than their country.

## 2026-12-01 — Rooms with a tinted light no longer come out darker than their country.

## 2026-12-01 — Windows now say what happened right beside the button you pressed: Grab all, Give, Buy, Sell and the inn's buttons wait while MUME answers, then show what went, what was left (marked on the list), or MUME's refusal; the inn's offer reads as a quote, not a rent.

## 2026-12-01 — The launcher's install and update core: fetches only changed packs from a base release and its delta, checks every sha256, resumes broken downloads and switches the packs in at once (FEAT.424, slice 1).

## 2026-12-01 — Rooms with a tinted light no longer come out darker than their country.

## 2026-12-01 — The carved mountains of the Blue Mountains no longer close round the camera when you are inside one, and rooms dressed with torches are lit by them.

## 2026-12-01 — The carved mountains of the Blue Mountains no longer close round the camera when you are inside one, and rooms dressed with torches are lit by them.

## 2026-12-01 — Lone walls of rock gone from inside the Blue Mountains' carved mountains; rooms dressed with torches are lit by them.

## 2026-12-01 — The cracked stair up the Old Castle's yard walls is drawn broken and worn, and the Hidden Camp no longer shows a way down that does not exist

## 2026-12-01 — The Blue Mountains' great cavern reads as one space with one smooth rock floor; painted vaults get stone cornices.

## 2026-12-01 — The wooden bridge over the Mitheithel near Tharbad now lands on its eastern bank instead of hanging in the air.

## 2026-12-01 — The Blue Mountains' great cavern reads as one space with one smooth rock floor; painted vaults get stone cornices.

## 2026-12-01 — The Blue Mountains' great cavern reads as one space with one smooth rock floor; painted vaults get stone cornices.

## 2026-12-01 — The Blue Mountains' great cavern reads as one space with one smooth rock floor; painted vaults get stone cornices.

## 2026-12-01 — Woods named dense or thick (Dense Woods, Dense Forest, Thick Forest) now grow as thick as the deep woods instead of a few scattered trees.

## 2026-12-01 — The floating-pieces check of the side census runs again.

## 2026-12-01 — Keys and aliases shows whether the entry is yours (Core or Character) or inherited and what it overrides, with a taken key named under the input; the Gag editor can edit its rule by hand.

## 2026-12-01 — The check of floors the rooms' words state but the game does not draw now warns instead of failing.

## 2026-12-01 — Fixed missing textures on the castle, dungeon, town, forest, graveyard and survival props in play checkouts; the release check now follows a model's own texture files.

## 2026-11-30 — Play and test checkouts now hold only the release set (data/release/), and the gate names any file the game or bake uses that is missing from it; tools/store.sh pull --library gives a model maker every file. New tools/assets.py finds, requests, installs, reserves, retires and reports what the release holds; the troll kit is reserved for the warrens reshaping.

## 2026-11-30 — A new page, docs/current/asset-stores.md, lists every place the assets live today, who writes and reads each, and the planned split into a library and a release store (ADR 0193).

## 2026-11-30 — Elven village streets now have elven houses along their sides instead of empty land.

## 2026-11-30 — Smithies, forges, ironworks and mines lie on rough rock instead of the halls' paving; the materials read from every room's words are current again (walls, floors, roofs and builders of 420 rooms read for the new map), and a check keeps them so.

## 2026-11-30 — Elven places get a remade elven cottage and a new two-storey elven house, both far more detailed.

## 2026-11-30 — The elven village houses of the Grey Havens are elven cottages now, not Mannish timber houses.

## 2026-11-30 — The Log rule and Gag editors show their steps in order (sample, match, priority or effect, preview), with errors beside the pattern and a preview of the rule.

## 2026-11-30 — Settings shrinks to short pages such as Comfort, leaving the rest of the screen to the game.

## 2026-11-30 — Settings > Log and Transcript groups Gags and Highlights in one section that shows how many there are.

## 2026-11-30 — Fixed a script error when a filler roof in a town's local space had no room beside it (Fornost).

## 2026-11-30 — Tests: input_routing_smoke passes again; it lets the session be quiet before the level request goes.

## 2026-11-30 — Settings > Interface is grouped by task: Layout, Readability and View, then the labels over the world.

## 2026-11-30 — Tests: action_rules_smoke passes again; the Aggressive and Wimpy mood buttons are listed as always available.

## 2026-11-30 — Settings > Discovery says what Discovery mode does and, while it is off, why its options are greyed; the portal signs have their own section.

## 2026-11-30 — Tests: a smoke holds that every window closes on Escape (the start screen excepted).

## 2026-11-30 — Window buttons say what they do: Create character, Create profile, Save profile, Rent and log off at the inn, Save rule, Save gag.

## 2026-11-30 — Settings: Graphics is grouped into Display and Preset, Performance and Advanced quality; Data and logs into Local recording, Shared data and Developer tools.

## 2026-11-30 — Graphics settings mark changes that wait for a restart on their row and sum them up at the top of the page.

## 2026-11-30 — Settings lists its categories in a rail on the left when there is room, or a drop-down when narrow; each page keeps its scroll position.

## 2026-11-30 — Tests: log_off_smoke passes again; it sets up a known, quiet room before Log off asks the innkeeper.

## 2026-11-30 — The quick gate no longer refuses a branch for changing many files.

## 2026-11-30 — Cellars under huts and houses now stand below them, so their ways down climb a real step.

## 2026-11-30 — Tharbad sentry box (93651) is walled on the south from inside again: a building beside a placed gem keeps its own wall.

## 2026-11-30 — Blue Mountains: smithies, the tavern and the inn keep all their furniture beside the new pieces; one throne and one feast table per hall

## 2026-11-30 — Room curation: a skill and two tools to dress a zone room by room and find the models we already have

## 2026-11-30 — Cave rooms that lie side by side now open into each other straight, so a side passage is no longer hidden behind a rock overhang when you stand in the room (118889 and four more).

## 2026-11-30 — A tree platform, a talan or a tree top now stands above the room its way up leaves from, and a sunken room below the room its way down leaves from, instead of a little under or over it.

## 2026-11-30 — A cellar under a hut or a house (A Hidden Cellar, A Storage Cellar, Below the Tree) now stands a storey below the room its way up leads to, instead of on the same floor.

## 2026-11-30 — Cobbled and flagstone roads on open land, wooden bridges and boardwalks, rush-strewn stables and marble halls now show the floor their description names, wherever the room stands.

## 2026-11-30 — The Very Deep Crevice in the Misty Mountains west is an open cleft again: the ledge stays high and the crevice floor and the steep slope lie far below it, instead of one flat rock block; the Troll Caves' Stone Staircase and its two rooms stand in the cave's rock again after their move.

## 2026-11-30 — Windows and dialogs use larger text (18 titles, 14 text, 13 controls) and 28 px buttons; the in-play HUD keeps its small text. A window taller than the screen scrolls its body. The shop shows Buy N with the total beside the count, and Log off says Rent and log off.

## 2026-11-30 — Recorded the user's choice for Rivendell: a deeper gorge, with higher rims and a lower Bruinen, so the falls and rapids drop far more.

## 2026-11-30 — Windows now fit beside the room info at 1280x800 even with a wide room panel; the shop, Keys and aliases and the account view narrow and reflow. Windows that narrow get a size button at the top right: small fits beside the room info, large may cover it (small by default in the game online, large offline and before login).

## 2026-11-30 — Added the asset census (tools/asset_census.py): for every store file, whether the game can need it and why, with a report of what a release could leave out.

## 2026-11-30 — Filed FEAT.442, an illustrated newcomer guide shown while the first start prepares its shaders.

## 2026-11-30 — The project is officially named Indemma (logo in tengwar); recorded how the store splits and how releases update.

## 2026-11-30 — Filed FIX.740: a landing that cannot bring the user's checkout along must say so loudly.

## 2026-11-30 — Changed: one more code folder (the app) is strictly typed (no behaviour change).

## 2026-11-30 — The Zone cards' paintings and the area music are now part of the game's own files (a store pack), so a release shows the paintings without MMapper's folder.

## 2026-11-30 — Added: the dialogs review (docs/reviews) and its nine tickets (FIX.739, FEAT.431-438).

## 2026-11-30 — Changed: a trouble's card opens beside its row in the column, covering no other row.

## 2026-11-30 — Changed: troubles now stack in a column at the right edge (the newest at the bottom, the rest move up), and good effects show only under the portrait (FEAT.412, ADR 0191).

## 2026-11-30 — Blue Mountains crafts quarter: looms, wheels, the furnace and the work benches stand in the workshops' middles

## 2026-11-30 — Doors and gates into places no longer stand on a grey slab of rock the game laid under them.

## 2026-11-30 — Tickets: one more floating house front noted under FIX.708.

## 2026-11-30 — Tickets: Ost-in-Edhil rooms west of the lower path drawn as nothing filed.

## 2026-11-30 — Docs: cave-mouth work state noted

## 2026-11-30 — Houses at ways the bake cannot seat keep today's drawing.

## 2026-11-30 — Shut cave doors and root curtains now cover the whole opening they close.

## 2026-11-30 — Houses at ways the bake cannot seat keep today's drawing instead of vanishing.

## 2026-11-30 — A hidden rock door in a cave opening no longer shows a thin black slit at its foot.

## 2026-11-30 — MMapper (the mapper) now reads MUME's text lines from the shared mume3d-libs library, the same copy the game's built-in core uses.

## 2026-11-30 — Changed: three more code folders are strictly typed (no behaviour change).

## 2026-11-30 — Filed FIX.736: 24 rooms keep an old house model because write_in_place() never replaces one.

## 2026-11-30 — The Windows release build starts under Wine with its native libraries (band bodies, highlights, the built-in MMapper core) and ships no Qt or MinGW runtime DLL.

## 2026-11-30 — The game's built-in MMapper core is now built from the shared mume3d-libs repository; its Godot wrapper is named mumecore_godot.

## 2026-11-30 — Changed: the release manifest and pack loader read their numbers and lists with strict types (no behaviour change).

## 2026-11-30 — Changed: two more code folders are strictly typed (no behaviour change).

## 2026-11-30 — Changed: strict typing will also cover the tests, after the game's code.

## 2026-11-30 — Filed FIX.735, a ragged lip over a way down cut in the land (518 mine shaft), split from FIX.715.

## 2026-11-30 — Agents resume a failed landing package after a fix instead of baking it again, and a context reload now rereads the role's own rules and checks the rules a session carried over.

## 2026-11-30 — Cave mouths and holes show shades and a way going deeper in their dark, with a soft ragged border into the stone round them.

## 2026-11-30 — The dark inside cave mouths, doorways and holes now shows faint shades and the floor or walls going deeper, instead of one smooth dark, and stays a neutral dark at night.

## 2026-11-30 — Dark grey boxes no longer float where a moved room or a miniature's street used to stand (Grey Havens yard by 110560).

## 2026-11-30 — Recorded where the MMapper libraries live (mume3d-libs) and the release hosting (GitHub Releases and Cloudflare R2).

## 2026-11-30 — Houses drawn inside a village or a town no longer stand on a green square: the ground round each takes the street or yard it opens onto.

## 2026-11-30 — The data collection question is asked once, after the game has finished starting.

## 2026-11-30 — The data collection question no longer opens while the game is still starting; on a first start it froze the game.

## 2026-11-30 — Planned the release launcher (graphics check, downloads and updates), a three-platform release pipeline and static Qt for macOS; the MUME text readers now live in their own library.

## 2026-11-30 — Bake: a way graded across a side no longer cuts into the floor of a room standing between its two rooms (the 97983 rock pillar's dent)

## 2026-11-30 — The release builder now also makes the Windows native libraries (one DLL each, Qt and the compiler runtime inside), checked to load under Wine.

## 2026-11-30 — A release and a checkout keep their captures, zone-scout records and props-editor saves in the user folder; nothing writes the project's data folder any more.

## 2026-11-30 — Release build: tools/release/build.sh makes a Linux release as separate packs with one manifest; its MMapper core library carries Qt inside and runs on glibc 2.35 or newer.

## 2026-11-30 — Blue Mountains: the guilds' upper floors no longer hide the carved mountains in the great cavern

## 2026-11-30 — Blue Mountains halls: floors by hall kind (ruby hall, homes, shrines, market avenue), Trader's Way's painted sky and Kizdin Crafts' carved ceiling

## 2026-11-30 — The roofs check knows that a house on a levelled house floor has no turf skirt.

## 2026-11-30 — In the Blue Mountains halls the great cavern's darkness hangs high above its carved mountains, and no roof lids hang over the underground avenues.

## 2026-11-30 — The Blue Mountains workshops draw what their words name: looms, spinning wheels, wool bales, potter's wheels, toy shelves, a bloomery furnace, smelting pots, tanning vats, hide frames and kilns.

## 2026-11-30 — Paved ground the rooms' words state (a castle gate's broken tiles, an old stone road) is drawn as stone, no longer as the next room's earth.

## 2026-11-30 — Miniature walls: the census separates miniatures standing on one another's footprints (Hobbiton's road) from land sides, and counts closed miniature sides with no wall; one rule decides which line the land leaves to a miniature.

## 2026-11-30 — The Blue Mountains crafts quarter is furnished from its rooms' words: smelting pots, kilns, tanning vats, hide frames, desks, lanterns, carts of cloth and iron, dwarven forges.

## 2026-11-30 — The three mountains of the Dwarven Halls' great cavern now stand over their guild halls.

## 2026-11-30 — Villages on a hillside now step up the slope house by house, and town houses no longer stand on square green pads.

## 2026-11-30 — The row of effects under the portrait is back; for now the effects show both there and at the lower right, until a play test decides how to split them.

## 2026-11-30 — Hand-over check: a branch waiting for the bake is no longer refused because a test it adds is red before the bake (FIX.728)

## 2026-11-30 — A ring now drains round an effect's icon where its length is known: solid where your character's own past lengths are measured, dimmed and dashed where only the community's timing is known, and a "!" once it runs past its usual time.

## 2026-11-30 — On a first start the data collection question no longer covers the start panel: it is asked once, after the first login, when nothing is going on.

## 2026-11-30 — A way down cut in the land (518's mine shaft and the like) shows its stone lip going down into the dark instead of a flat black square.

## 2026-11-30 — The effects at the lower right are now icons, with the word beside the important troubles, and the row of effects under the portrait is gone; a click on an icon shows what it is, and casting a spell again from there now takes a double click instead of a click.

## 2026-11-30 — The effects at the lower right are now icons, with the word beside the important troubles, and the row of effects under the portrait is gone; a click on an icon shows what it is, and casting a spell again from there now takes a double click instead of a click.

## 2026-11-30 — A way down's well shows its stone at the lip going down into the dark, and every opening's dark has a clearer, lighter rim.

## 2026-11-30 — Exit openings (cave mouths, burrows, barrow doors, shafts, holes, recesses) are no longer flat black: each is a dark that fits its opening, lighter at the rim and deeper in the middle, and goes darker at night.

## 2026-11-30 — Losing a protection such as shield or sanctuary is now said once, beside the character's frame, instead of in the lower right too; in a fight the effect notices join into one line per effect; hunger and thirst coming and going are noticed again.

## 2026-11-30 — Losing a protection such as shield or sanctuary is now said once, beside the character's frame, instead of in the lower right too; in a fight the effect notices join into one line per effect; hunger and thirst coming and going are noticed again.

## 2026-11-30 — A catalogue of the game's messages about the character and one table of where each is shown are written down; the client follows it in a later step.
