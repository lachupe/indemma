# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-07 — FIX.996 names the cause on the AMD Mac: a GPU timeout in the land bake's first draw.

## 2026-12-07 — FIX.996 names the land shader as the cause on the AMD Mac: the Vulkan device is lost in the land bake and the AMD OpenGL driver aborts translating it.

## 2026-12-07 — FIX.996 records that the macOS warm-up stops at 79 percent, the land shader suspected.

## 2026-12-07 — FIX.996 notes memory exhaustion as the likelier cause of the macOS start-up crash.

## 2026-12-07 — FIX.996 filed: the macOS release crash on a two-adapter Intel MacBook Pro.

## 2026-12-07 — The notice and the readme name the author as Azazello.

## 2026-12-07 — PERF.15 now holds one plan for making the land's and the floors' shaders small in play.

## 2026-12-07 — FIX.987 facts and two P3 tickets filed.

## 2026-12-07 — docs: FIX.987 filed, the cause of float_smoke's red (ladder tops planned before the fine ground's last write)

## 2026-12-07 — A pooled map list starts the tests the verifier named first before the rest, as unpooled runs do.

## 2026-12-07 — tools: a ticket capture of many views runs as several Godot runs that each fit the 900 s light-job limit, instead of one run cut at 900 s

## 2026-12-07 — client: engine errors sent with a bug report no longer carry the character's profile folder name

## 2026-12-07 — tools: tools/job.sh start --when-free NAME -- CMD waits in one first-come queue (no package, low memory pressure); hand-written wait loops over job.sh list are refused

## 2026-12-07 — docs: FIX.986 filed, the exit-leak regression that holds five tickets off prove

## 2026-12-07 — tools: the verifier notices a finished test part at once (it waited up to 2 s), and test_quick_gate runs in about half the time

## 2026-12-07 — docs: FIX.986 filed, the exit-leak regression that holds five tickets off prove

## 2026-12-07 — docs: FIX.986 filed, the exit-leak regression that holds five tickets off prove

## 2026-12-07 — docs: FIX.986 filed, the exit-leak regression that holds five tickets off prove

## 2026-12-07 — tools: an off-screen capture Godot no longer runs on after its slot's time limit

## 2026-12-07 — Pooled map tests: a header asking for more than the pool gives runs alone, and the slot key stays with its Godot.

## 2026-12-07 — The map tier runs its tests in pooled shared Godots (one engine start and one parsed map per group instead of per test); the 14 tests over 8.5 GB or 200 s keep a Godot of their own.

## 2026-12-07 — tools: a shared landing red must fail main's own checks

## 2026-12-07 — A landing no longer takes a red as main's when the same test fails for another reason.

## 2026-12-07 — Picture check of the last 9 arch tickets: FIX.370 sent back to fixing, 8 retakes; the debt is down to 25.

## 2026-12-07 — Picture check of 10 more tickets: 3 passed to you, 2 sent back to fixing, 5 retakes.

## 2026-12-07 — FIX.924 and FIX.917 proven by named tests and closed.

## 2026-12-07 — Picture check of 10 more tickets: 1 passed to you, 3 sent back to fixing, 6 retakes; FIX.978 rewritten.

## 2026-12-07 — Picture check of 10 more tickets: 1 passed to you, 1 sent back to fixing, 8 retakes.

## 2026-12-07 — The land stage is computed in every bake pass again; the store no longer keeps or reads back its whole result.

## 2026-12-07 — Ticket pictures start at noon and a map edit's first picture is taken from the player's own camera.

## 2026-12-07 — 21 more tickets proven by their own tests and closed.

## 2026-12-07 — Two bake-speed tickets and FIX.984 filed (the land stage bytes move with the hash seed in tests).

## 2026-12-07 — The map-tier memory and sharing report is written; PERF.57-59 filed.

## 2026-12-07 — A cave or house footprint beside a cliff the bake closes now stands at the cliff's far end instead of the room's floor.

## 2026-12-07 — The same bake twice now writes the same world.json and heights.json: run timings, cache counts and the date are in the bake's log, not in the land's files.

## 2026-12-07 — A bake of unchanged inputs reads its height windows back instead of solving all of them again in every pass.

## 2026-12-07 — Front stairs stand on their room's flat ground instead of reaching past its edge.

## 2026-12-07 — Front stairs stand on their room's flat ground instead of reaching past its edge.

## 2026-12-07 — Front stairs stand on their room's flat ground instead of reaching past its edge.

## 2026-12-07 — Proofs of the last bake batch written into FIX.970-972; FIX.981 filed: the landing rule should compare the failing check lines.

## 2026-12-07 — A miniature room lifted off its ground keeps its own floor inside a stepped village terrace.

## 2026-12-07 — The bake reads every data file it uses as an input of its key, so a changed file is never skipped.

## 2026-12-07 — A building's ground no longer joins the field beside it as flat ground across a step; the bake decides which rooms meet it.
