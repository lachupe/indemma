# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-26 — The strip in the upper right corner now shows icons and two steady number fields, explained on hover and click; the clock and the moon moved to the minimap's lower right corner.

## 2026-12-26 — Changing anti-aliasing no longer makes the next start compile all shaders again, and on OpenGL the game says so before the sun's shadows make the picture stand still.

## 2026-12-26 — The land no longer stays pale and without its ground pattern after a game start with the shaders already compiled.

## 2026-12-26 — Wet dirt roads show separate puddles instead of a net of thin blue-grey veins.

## 2026-12-26 — A failed embedded connection stops sending commands and reports the original error once.

## 2026-12-26 — Lines typed while the embedded connection opens now reach MUME once, in order.

## 2026-12-26 — Editing a character keeps recent settings, and a delayed save can no longer bring a deleted profile back.

## 2026-12-26 — Unreadable map knowledge stays intact and the console warns when new discoveries cannot be saved.

## 2026-12-26 — A friend's charmed creature keeps its side when a name is lost for a moment in a fight.

## 2026-12-26 — A friend's charmed creature no longer changes sides in the middle of a fight.

## 2026-12-26 — Daylight keeps its brightness, with quieter greens on trees and grass.

## 2026-12-26 — Fixed repeated dialog opens and viewport resizes preserving proper popup sizing and unclipped buttons.

## 2026-12-26 — Refreshed the nine world, camera, miniatures, and instances illustrations in the newcomer guide.

## 2026-12-26 — Found hidden plank doors now show boards, iron straps, and a latch like ordinary timber doors.

## 2026-12-26 — Fixed map request, data program, and picture-request dialogs opening in narrow, overly tall windows.

## 2026-12-26 — Fields show their crop rows in all directions again, puddles on dirt roads reflect the sky, and paved roads are mid-grey.

## 2026-12-26 — Going up or down a stair, your figure now walks on its treads.

## 2026-12-26 — No stone or timber slab hangs in the open air over a stair or ladder

## 2026-12-26 — Own-cell cliffs beside tree platforms now survive the planes join without wander_off pulling their edge down to the platform's land.

## 2026-12-26 — Rivers and lake shores wind instead of running ruler-straight.

## 2026-12-26 — No black strip under the ceiling where a built hall opens into a cave.

## 2026-12-26 — Rivers and channels wind between their banks instead of running in straight strips.

## 2026-12-26 — Hold tree platform cells through the planes join passes so adjacent own-cell banks cannot spill into them.

## 2026-12-26 — A small stone building on a hilltop is no longer entered through a mouth of rock.

## 2026-12-26 — A great hall is now cave or masonry throughout, and its ceiling is closed where it meets bare rock.

## 2026-12-26 — Cliffs and steep slopes stated beside a tree platform now rise inside their own room's edge while leaving the platform's cell free.

## 2026-12-26 — Some cave mouths that hung over a slope now sit on the ground.

## 2026-12-26 — Record palisade ring gates that hang their own gate (3902:west, 3933:east) as none in mouth_seats.json drawn, and add missing drawn words for secondary portal.spaces faces (including framed cave mouths 112226:west and 119310:north, which now draw as free_rock instead of falling back to inset)

## 2026-12-26 — The crags under stair heads and ladder tops in the open are gone.

## 2026-12-26 — A door no longer stands to one side of the opening in its wall.

## 2026-12-26 — Some slopes in caves now rise toward the place they lead to, so you no longer come out facing back.

## 2026-12-26 — The land round Rivendell follows its rooms' words more closely: slopes, banks and drops stand where the text puts them.

## 2026-12-26 — In the Troll Warrens a hole in a cave ceiling now sits over the climb that leads up to it.

## 2026-12-26 — One road of dark squared stones keeps its dark stones.

## 2026-12-26 — Paved roads are the grey of their stones instead of nearly black.

## 2026-12-26 — Openings between caves are rounded, ragged holes in the rock instead of square cuts, and ways from caves into built rooms are no longer squeezed narrow.

## 2026-12-26 — A house roof of the older kind no longer reaches into a room standing over the ground beside it, and the ceiling of a room meets the low wall of a small house beside it.

## 2026-12-26 — Openings from built rooms into caves are broken rock instead of square cuts, without a black line at the sill.

## 2026-12-26 — Walls between built rooms and caves stand again, and their doors hang in openings of their own shape.

## 2026-12-26 — The roofs of Tharbad can be walked: over the inn block, across a timber crossing, up a ladder to the old tower's top

## 2026-12-26 — The street walls of Tharbad are stone like its houses, with shuttered windows in part.

## 2026-12-26 — The Chief of Thieves' house north of Master Road in Tharbad is a stone house of two storeys instead of a plain box.

## 2026-12-25 — The fight line has a Look button: one press, one look.

## 2026-12-25 — Added three new pages to the newcomer guide: Logging off, Discovery and offline play, and Sound.

## 2026-12-25 — Added four new pages to the newcomer guide: Finding your way, Fighting, Help with keys, and Reporting a problem.

## 2026-12-25 — Refreshed nine UI and Settings illustrations in the newcomer guide and updated the slots page for F1-F12 default bindings.

## 2026-12-25 — Fewer hitches the first time you enter a town or a cave: more is prepared at the start, so the very first start takes a little longer.

## 2026-12-25 — Speed up bake test suites for floor pictures, far levels and step folders with zero lost checks.

## 2026-12-25 — Creatures that leave a room and return, or come out of a fight, stand where their kind stood before.

## 2026-12-25 — The game gives memory it no longer needs back to the system once it has started.

## 2026-12-25 — Sped up the quick-gate, cache, verifier, slot, lease, job-wait and landing test suites.

## 2026-12-25 — Exempt stand-in play server launches from godot_slot timeout cap so post-ready lifetime applies

## 2026-12-25 — Count play server client lifetime from ready and save per-step screenshots on check --pictures

## 2026-12-25 — GameHands now types into TextEdit/CodeEdit fields, prefers exact button text in press, and lists/activates visible PopupMenu items.

## 2026-12-25 — Guild windows now show a teacher's practice table even when the guildmaster's room description does not match the name MUME prints for prac.

## 2026-12-25 — Internal: teach stand-in play server MUME shop, guild, inn, trophy, and news replies, and skip NUL padding lines in .mov replay.

## 2026-12-25 — Added the Connecting page and refreshed key, mouse, stat, and door diagrams in the newcomer guide.

## 2026-12-25 — Grass no longer grows up through the floor of a ruined farmhouse.

## 2026-12-25 — Bushes, reeds and fallen wood no longer poke in through house walls.

## 2026-12-25 — In the ruined farmhouse you now stand on its floor, and the floor no longer ends at your feet.

## 2026-12-25 — The sentry house at Tharbad's north gate no longer sometimes shows a round green hobbit door.

## 2026-12-25 — Hedges and thickets no longer turn nearly black when seen from far off.

## 2026-12-25 — Every spell lands with one sound of its own

A spell now sounds once, when it lands, with its own sound or its group's; the flight is silent and the casting murmur stays.
A lost armour, shield or sanctuary rings, and the cure spells, silence, colour spray and the rest each have their own.

## 2026-12-25 — Every spell lands with one sound of its own

A spell now sounds once, when it lands, with its own sound or its group's; the flight is silent and the casting murmur stays.
A lost armour, shield or sanctuary rings, and the cure spells, silence, colour spray and the rest each have their own.

## 2026-12-25 — Fixed casting spinner backspaces accumulating in the transcript and log.

## 2026-12-25 — Release notes for 0.4.1.

## 2026-12-25 — The ground around houses in Hobbiton, on the coast and near Bree is no longer black.

## 2026-12-25 — Stand-in play server supports timed powwow .mov log replay with speed, cap, and replay-stop

## 2026-12-25 — Long group call banners and lines above the bottom bars now wrap between the Log and the lower-right corner instead of overlapping them.

## 2026-12-25 — Character plays queued while MUME's character list is paging are now held if the entry gate closes or show a warning notice if sending fails, rather than dropping silently.

## 2026-12-25 — Release notes for 0.4.0.

## 2026-12-25 — The newcomer guide now uses six chapters with the data question last and corrected text.

## 2026-12-25 — A house you step behind opens again without risking the graphics limit in a crowded street

## 2026-12-25 — Grass no longer comes up through the floors of houses.

## 2026-12-25 — A ruined house opened toward the camera no longer shows a black floor with grass growing out of it; the ground shows instead.

## 2026-12-25 — A ruined house opened toward the camera no longer shows a black floor with grass growing out of it; the ground shows instead.

## 2026-12-25 — A ruined house opened toward the camera no longer shows a black floor with grass growing out of it; the ground shows instead.

## 2026-12-25 — The floor of the webbed tunnels is woven of branches and web at your own size, instead of one enlarged piece of bark.

## 2026-12-25 — On bridges people use the whole deck in and out of a fight.

## 2026-12-25 — On bridges people use the whole deck in and out of a fight.

## 2026-12-25 — In a fight each side keeps its half of the room, whoever is being hit stands in front of the others, those who trade blows stand together, and the camera comes closer to show the whole fight.

## 2026-12-25 — In a fight each side keeps its half of the room, whoever is being hit stands in front of the others, those who trade blows stand together, and the camera comes closer to show the whole fight.

## 2026-12-25 — In a fight each side keeps its half of the room, and whoever is being hit stands in front of the others.

## 2026-12-25 — In a fight each side keeps its half of the room, and whoever is being hit stands in front of the others.

## 2026-12-25 — In a fight each side keeps its half of the room, and whoever is being hit stands in front of the others.

## 2026-12-25 — Clear stale guild teacher tables on room change and stop showing an unrelated previous teacher when a named guildmaster gives no table.

## 2026-12-25 — Test runs and captures no longer play the game's sound on the desktop.

## 2026-12-25 — Test runs and captures no longer play the game's sound on the desktop.

## 2026-12-25 — The Curving Bridge beside A High, White Bridge no longer has stone walls hanging beside it.

## 2026-12-25 — The bridge at A High, White Bridge no longer has a stone wall hanging beside it.

## 2026-12-25 — Higher ground beside a lower room now stands at its full height with a rock face where no room lies under it.

## 2026-12-25 — The observatory, the long canvas tent and two tree homes no longer show a dark floor strip.

## 2026-12-25 — Rooms with a skylight, a hole in the roof or no roof told no longer show a dark floor strip.

## 2026-12-25 — Ruined rooms whose roof the map does not describe no longer show a dark floor strip.

## 2026-12-25 — Rooms whose roof the map's own words tell is whole no longer show a dark strip on the floor, with or without a sun flag. Rooms with a broken or unknown roof keep their sun.

## 2026-12-25 — A dark culvert under the road has its stone vault again instead of open sky.

## 2026-12-25 — A second front stair beside one at a face keeps the land bound.

## 2026-12-25 — The registry row for a front stair's plate follows the reaching rule.

## 2026-12-25 — A bright bookcase no longer stands in a cave where it does not belong.

## 2026-12-25 — A front stair's flat ground no longer reaches into a river.

## 2026-12-25 — Front stairs keep their place and their room's flat ground now reaches them, so more way-down openings stand inside their plate.

## 2026-12-25 — Every bake now records what became of each hand-set house model, house interior, building, built floor and elven roof.

## 2026-12-25 — The bake's hand receipts now answer the land, water and plant lines.

## 2026-12-25 — The hand's river courses and summits now answer in the hand receipt book.

## 2026-12-25 — Every bake now records what became of each hand-set sky, light, look and ceiling line of a room.

## 2026-12-25 — A road between two road rooms in line with an empty square between them now runs straight and keeps its width.

## 2026-12-25 — Some doorways in sunken halls are no longer half filled with rock.

## 2026-12-25 — New default keys: L look, C score, O comms, Y target, Z exits, X door, F1 kill, H and J swap mood and casting, and the key left of 1 shows your sheet while held.

## 2026-12-25 — A play waiting for the world is dropped, with a message, when you choose something else.

## 2026-12-25 — Choosing a setup on the way into the world now enters once the world is ready, instead of returning to the character list.

## 2026-12-25 — A long message above the bottom bars now wraps instead of being drawn over the Log.

## 2026-12-25 — The top of the window has one strip at the right with music, status, link, report and a gear for settings. Ctrl+L switches between the Log and the transcript.

## 2026-12-25 — Doorways in narrow rooms are no longer half covered by a plain slab.

## 2026-12-25 — Ceilings now fit their place: elven rooms have smooth plaster like their walls, houses boards, caves rock, and only dwarven halls keep the stone block tiles.

## 2026-12-25 — Shop, guild and trophy windows no longer say they are asking after the request has ended.

## 2026-12-25 — The News, Justice, FAQ, board and tracking windows no longer show MUME's prompt as part of a reply; an empty news listing says "No posts".

## 2026-12-25 — The status page shows each machine's swap beside its memory and disk.

## 2026-12-25 — A small stone building's floor no longer lets the ground show through beside it, such as the dirt wedge and dark strip inside the sentry house before Tharbad's north gate.

## 2026-12-25 — Small elven houses in Rivendell and the Grey Havens have the same roofs as their neighbours

## 2026-12-25 — Roofed rooms share one shade mesh, so the sheets can be drawn together.

## 2026-12-25 — Cliffs and hills beside a platform up in the trees no longer grow up through it.

## 2026-12-25 — Bridges built from a fallen trunk or stone model stand high enough over the river below for people to walk under them.

## 2026-12-25 — Bridges drawn as models record how far they hang under their roadway.

## 2026-12-25 — Platforms up in trees no longer lie inside the hill; they stand clear over the ground beneath them.

## 2026-12-25 — The cave mouth at Burned, Blackened Glade stands inside the room, off the chasm's edge (after the next map bake).

## 2026-12-25 — The rock door to the Old Orc Caves east of Mountain Trail is drawn in the cliff.

## 2026-12-25 — The great oak south of Old East Road is now a living tree with a platform in it.

## 2026-12-25 — The two elven archways of Crab Lane and Rivendell sit in their city's own wall; no other side changes.

## 2026-12-25 — none, the gate import files the two city archways need.

## 2026-12-25 — Littered ground plants and stones now thin out as you zoom out, instead of multiplying.

## 2026-12-25 — Roofed rooms keep the sun off the floor only where the map says the room gets no sun.

## 2026-12-25 — Wall art the rooms describe as faded or worn now looks faint.

## 2026-12-25 — the two elven archways in Grey Havens and Rivendell now show their small and carved gate.

## 2026-12-25 — none.

## 2026-12-25 — The hills along the map's border no longer stand in flat steps.

## 2026-12-25 — Walls between built rooms and caves stand again, and their doors hang in openings of their own shape.

## 2026-12-25 — Roofed rooms no longer show a dark strip of shadow along a wall where the sun came through the roof.

## 2026-12-25 — The Grey Havens small archway is one smooth round arch.

## 2026-12-25 — The two new city arches pass the wall kit registry check.

## 2026-12-25 — Three halls with an iron throne and two with a marble throne now show them.

## 2026-12-25 — Tharbad's south gate is a proper gatehouse of the city wall's stone, with two great oak and iron leaves.

## 2026-12-25 — Small stones in the caves now show the rock's grain.

## 2026-12-25 — Small stones in the caves, and those round the opening of a way down, are no longer drawn black.
