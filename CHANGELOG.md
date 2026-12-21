# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

## 2026-12-21 — Removed the Machines and tickets tab; Machines now live on Overview, Tickets by stage on Topics with explicit Open / In progress / Handed over / Landing / Verify / Closed columns, and a compact Tickets summary widget on Landings.

## 2026-12-21 — Simplified session and coordinator overhead: inbox folds old broadcasts by default, automatic reconciliation and the Workers tab are disabled, coordinator no longer wakes on plain agent replies, landed tickets without a request screenshot and camera close directly as done, and the status.py wait nag is removed.

## 2026-12-21 — The status board's Waits on you section now shows only tickets actually waiting on you, the Lost section and Journal tab are hidden, and sessions no longer have to write separate journal reports before handover.

## 2026-12-21 — The launcher now shows separate Download and Disk (unpacking and checking) progress bars.

## 2026-12-21 — Ruined field walls look the same with fast rooms on, and stone-block yards keep their wagon of stones and the rubble its stones and boulder beside the new models.

## 2026-12-21 — A later terrain pass can keep hilltops above the surrounding ground without steepening paths past their limits.

## 2026-12-21 — The paths climb to Craggy Summit, and Thorny Bluff stands above the woods below Twisted Ridgeline.

## 2026-12-21 — The approaches to Cloudcapt Mountains climb from the basin, and the walk from Highland Dale descends into Hidden Hollow.

## 2026-12-21 — Lofty Zenith rises above the approaches from Sheltered Basin.

## 2026-12-21 — Outdoor paths in local spaces now follow their own tree and shrub descriptions.

## 2026-12-21 — Described thickets stand on dry land and map edits can set trees and undergrowth independently.

## 2026-12-21 — Roots described as dangling from cave ceilings now hang overhead.

## 2026-12-21 — Outdoor tree density follows room descriptions, including sparse stands and forested mountains.

## 2026-12-21 — Cave mushrooms use their described glow, colour or size.

## 2026-12-21 — Natural caves now favour the formations described in the room and leave space around floor models.

## 2026-12-20 — Grass and other terrain plants meet slopes after room tiles load.

## 2026-12-20 — Mountain tops follow local slopes and preserve climbs between peaks.

## 2026-12-20 — The bake reports which hilltops still fall short after the final terrain adjustments.

## 2026-12-20 — A high neighbouring summit can no longer pull a hilltop above its lift limit.

## 2026-12-20 — A hilltop can rise above surrounding paths even when no cliff marks its sides.

## 2026-12-20 — Tests fail when they read a map that never went through the bake; the remaining readers are listed in a ratchet that only falls.

## 2026-12-20 — The way in behind the Glanduin falls (12353 east) shows the waterfall's dark opening only, no rock door over it.

## 2026-12-20 — A climb up to a bridge with no drop beside the deck stays a climb instead of becoming bank stairs.

## 2026-12-20 — Every hand room field now names how it is answered (receipt, held check, or the ticket that will answer it); new fields cannot go unanswered and the open ones only fall.

## 2026-12-20 — A pier's way down to water with no way back up is the ladder past its end again, not a stair flight read from the shore's words.

## 2026-12-20 — The census and readings tools ask the one list of water terrains instead of their own.

## 2026-12-20 — Refit the troll doorway model to 1.4 m deep centred on its origin so door leaves seat properly in its throat.

## 2026-12-20 — Stone blocks, rubble, beehives, nests, crystals, cocoons, corpses and ruined field walls are now real models instead of boxes, cones and stretched stones.

## 2026-12-20 — Huts and houses that only stand side by side inside a place are separate buildings again (one roof only where a hand says so, as for the east priest's temple), and the land beyond a place like the Grey Havens is no longer drawn as sea along a whole side when its water touches the edge in one spot.

## 2026-12-20 — The rocky cliffs and scree along the roads no longer show black triangles on their faces.

## 2026-12-20 — Brush rooms now grow the bushes their descriptions name, several kinds mixed, instead of fields of identical grey cones.

## 2026-12-20 — The rock you climb onto at open-air ways up (such as the mossy rock at 10037) is now grey, textured and uneven with worn ledges up its face instead of a dark block, and a climb up into a tree is drawn as a trunk with a platform in its branches instead of a rock.

## 2026-12-20 — Two player bodies (an elf warrior, a man cleric) now curl every finger properly.

## 2026-12-20 — Send a performance report from Settings → Profiles & Data, including frame statistics and the slowest frames.

## 2026-12-20 — The missing scenery tool ranks local fixed props from registry decisions.

## 2026-12-20 — The Tripo bodies close their hands in the idle, the walk and the punches instead of holding them open with the palms up.

## 2026-12-20 — The minimap prepares its rooms and starting tiles before login so travel can reuse them.

## 2026-12-20 — The Linux launcher can start the game on native Wayland or X11. Startup logs show how long each room preparation stage took.

## 2026-12-20 — Rings around chests and corpses no longer compile a shader during play; they share one material that loads with the others.

## 2026-12-20 — Offline play gets a World menu and three buttons under the minimap for time of day, weather and ground; the day lasts two minutes and the weather changes slowly by itself.

## 2026-12-20 — A Ctrl+T you set to switch the view moves to the new keys (Ctrl+L the view, Ctrl+T the target), and view switches are written to the game log.

## 2026-12-20 — The coordinator wakes on direct messages, its own job endings, explicit retries and bake calls. Automated reminders wait in the inbox.

## 2026-12-20 — The coordinator checks unchanged work hourly, uses shorter reports and responds to new requests and job completion.

## 2026-12-20 — The status board shows daily token usage by provider, coordinator run and review.

## 2026-12-20 — Group management: a group button on a player who starts following you, and Remove, Make leader, Leave and Disband in the group's own menu.

## 2026-12-20 — Group management: a group button on a player who starts following you, and Remove, Make leader, Leave and Disband in the group's own menu.

## 2026-12-20 — Group management: a group button on a player who starts following you, and Remove, Make leader, Leave and Disband in the group's own menu.

## 2026-12-20 — A player who starts following you gets a small "group" button beside them, and the group frames' menu can now remove a member, make someone leader, leave the group or disband it (asked first).

## 2026-12-20 — VSync can be changed independently of the frame limit in the launcher and in game. Performance logs retain settings and timing history across restarts.

## 2026-12-20 — A climb up a rock in the open (such as the blue rock at 10037) is now one massive rock with holds on its face and the landing on top, not a thin column under a slab hanging in the air.

## 2026-12-20 — The player bodies no longer have a second face on the back of the head: 24 bodies are remade with their side views the right way round.

## 2026-12-20 — The last two remade player bodies are in: the Black Numenorean mage-scout and the orc shaman woman.

## 2026-12-20 — Eleven more player bodies are remade with proper proportions and full hands: a Black Numenorean scout, the elf scout, five uruk-hai and orcs, an orc shaman woman and three trolls.

## 2026-12-20 — A landed fix whose rooms did not change goes straight back to the open tickets instead of waiting for pictures.

## 2026-12-20 — A cliff taller than a ladder between two rooms is climbed by a switchback ledge cut into the face, not one tall ladder.

## 2026-12-20 — A rockfall door (loose rocks, a rock pile, a rockslide) now stays a heap of rocks once found instead of shrinking to one boulder, more rock-pile names draw as heaps, and the bank's rocks run up to it on both sides.

## 2026-12-20 — A way into a single tree drawn as a small place, such as Inside a Fallen Tree or A Lonely Mallorn Tree, now shows a tree trunk with its opening at the way; walking in, the trunk comes off and the rooms inside show.

## 2026-12-20 — The Laptop preset uses lighter terrain, lower model textures and less distant grass and switches to simpler distant models sooner.

## 2026-12-20 — External reviews reject self-review, mismatched run IDs and output inside project documentation.

## 2026-12-20 — Added tools/chatgpt_review.py for one-command copy-paste external reviews with working wl-copy/OSC 52 clipboard copy, merge-base diffs, and automatic Downloads/paste ingestion.

## 2026-12-20 — Ticket estimates select small, medium or large worker context windows.

## 2026-12-20 — Codex lists only indemma-index and loads the requested procedure from the skill catalogue.

## 2026-12-20 — Skills are grouped in folders with one generated source for every harness, so all sessions and machines use the same skill set.

## 2026-12-20 — The board's CLI session backlog uses the same stage labels as the board page.

## 2026-12-20 — The status board shows jobs and preview stages by phase, with fixed default launches, checks, captures, topics and legend.

## 2026-12-20 — The board shows one row per preview and distinguishes preparation, baking and tests. New map requests follow in-progress edits again.

## 2026-12-20 — Separate in-progress and handed-over ticket stages on tickets and the status board, require session name/worktree/branch and owner on pickup, and route all ticket updates through scripts.

## 2026-12-20 — Free-standing climbs up in outdoor rooms now draw as rock faces instead of ropes hanging from empty air.

## 2026-12-20 — Isolate status board tests from live INDEMMA_* session environment variables via a shared clean-environment helper.

## 2026-12-20 — Avoid argv length limit when reporting large store check failures in sync_checkout

## 2026-12-20 — Show all store check failure reasons and keep the full log path when sync_checkout store pull fails

## 2026-12-20 — Fix preview_bake step 2p rejecting its own preview folder files as folder-rule violations.

## 2026-12-20 — Packages now yield to gate landings queued before them while still running before landings queued after them.

## 2026-12-20 — Let the user's own checkout import run at the next package step boundary instead of starving behind packages.

## 2026-12-20 — Off-screen GPU runs no longer clash with the user's desktop X display

## 2026-12-20 — Fix lock-vs-reap race in StoppedRun test_dirty regression test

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
