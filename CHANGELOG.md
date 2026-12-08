# Changelog

One short entry per landed outcome, newest first: `## date — title (task ids; commit)` and at most two lines. Details live in
the task record (docs/tasks/) and the landing commit. Standing [decisions](docs/decisions/current-project-decisions.md) and
[contracts](docs/contracts/README.md) stay current. Older entries (2026-10-12 .. 10-17 and before): the archive's
history/changelog-*.md (next to the repo: `tools/store_paths.py` shows where), or `git show docs-archive-2026-10-21:CHANGELOG.md`.
`tools/changelog_roll.py` rolls entries past 300 lines or 7 days into the archive; tools/changelog_merge.py reads the `## ` lines.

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

## 2026-12-07 — A building's ground no longer joins the field beside it as flat ground across a step; the bake decides which rooms meet it.

## 2026-12-07 — A place's ground beside a cliff now stands where the rooms really meet it, so cliffs the room text describes are drawn.

## 2026-12-07 — An edit to the found layer's skies, masonry, chambers or spaces now rebakes what reads them.

## 2026-12-07 — An edit to a waterfall in the overlays, or to the bake's word tables for falls, marshes, desolation, cover, rock ranges, smials, model doors or course heights, now rebakes what reads it.

## 2026-12-07 — Cave floors between two linked rooms on different heights climb as a ramp a figure can walk, not a step at their side.

## 2026-12-07 — Where a cave's rock room meets another room on a slope, the two floors now meet at their side instead of leaving a step.

## 2026-12-07 — A raised room in a stepped village keeps its own height; the land no longer rises under it.

## 2026-12-07 — The stepped houses of Combe stand on the ground drawn under them.

## 2026-12-07 — Tickets filed: pictures drawn at the game clock (FIX.978), the cabin secret exit (FIX.979), the found/unfound capture set-up (FIX.980); three retakes asked for daylight.

## 2026-12-07 — FIX.973 re-marked: the secret-door closure fault belongs to the split only.

## 2026-12-07 — Picture check of 15 more tickets: 5 passed to you, 5 sent back to fixing, 5 retaken.

## 2026-12-07 — A landing no longer stops on tests that are already red on main; it names each one in its log.

## 2026-12-07 — FIX.975 filed: the land key changes on every bake because run timings sit in its files.

## 2026-12-07 — A test of the land's cuts follows the rule that a miniature cuts only the cells its rooms take.

## 2026-12-07 — A census names why 326 front stairs stand off their plate.

## 2026-12-07 — The stored land and the stored height windows are made again after an upgrade of numpy, Pillow or Python (minor), not read back.

## 2026-12-07 — Combe's stepped houses stand on the land under them.

## 2026-12-07 — The little stepped houses of Combe stand exactly on their ground

## 2026-12-07 — The little stepped houses of Combe stand exactly on their ground

## 2026-12-07 — The stored land stage's tests also cover a bake with no surface areas and one with raised summits.

## 2026-12-07 — A test proves that reading the land back leaves the piece store exactly as computing it again would.

## 2026-12-07 — The stored land stage is guarded by a test that its computing changes nothing outside its result.

## 2026-12-07 — The land stage keeps its result in the piece store and reads it back when nothing it reads has changed.

## 2026-12-07 — The land stage logs a digest of everything it reads (one named part each); nothing is skipped on it yet.

## 2026-12-07 — The land stage lays the rooms' heights with plain functions of one record (bake/land_lay.py) instead of closures kept in the bake's context; the land's bytes are unchanged.

## 2026-12-07 — The story cache keeps no shifts of a pass that read height windows back from the store, as it keeps none of a pass that forked.

## 2026-12-07 — A warm bake reads the solve's height windows back from the store: each of the three passes keeps its own.

## 2026-12-07 — Picture check of the first 14 tickets: all retaken, the missing views named in their records.

## 2026-12-07 — Test-only tickets proven and closed by their tests (23).

## 2026-12-07 — Houses and caves keep their front stairs on a plate the land around them can carry

## 2026-12-07 — The great eagle size test measures its drawn wingspan against the room

## 2026-12-07 — The creature animation test draws each mob with the model made for it

## 2026-12-07 — The sea colour test checks colours, not shader wording

## 2026-12-07 — The map tool's room query is tested against today's room ids

## 2026-12-07 — Huts and small houses by water no longer stand with a corner in the water (Hidden Islet)

## 2026-12-07 — An edit of the planes stage's tile steps (bake/planes_region.py) now reruns the planes step only, not the land, surface, paint and side steps.

## 2026-12-07 — Ways down from cave rooms to rooms below that are not caves stand over the way up again.

## 2026-12-07 — none of its own; the entrance test fix above carries the entry.

## 2026-12-07 — The entrance tests read a cave mouth at the water, as under a bridge, by one rule.

## 2026-12-07 — Two bake tests know the bake tools now live in bake/tools/.

## 2026-12-06 — Requests of 2026-12-06 filed: five map edits (MAPEDIT.1365-1369) and six reports held by the doors, double-wall and house-scale fixes.

## 2026-12-06 — Two map tests (discovery, ground_build) hand finish_load the landmark registry again; FIX.968 lists six further map-tier reds.

## 2026-12-06 — A main test result is now filed under the commit it tested, not under whatever main is when the run ends.

## 2026-12-06 — A release is built once for all three platforms: the game's packs are made once and each platform adds only its program files.

## 2026-12-06 — Planned for v0.2.0: the launcher updates itself first, then installs the rest with its new code.

## 2026-12-06 — v0.1.0 is a full release for Linux, Windows and now macOS.

## 2026-12-06 — The update build makes one launcher for both platforms again.

## 2026-12-06 — Release builds no longer stop on the world files the game stopped shipping on 12-05.

## 2026-12-06 — A small fix can now be released the same day: a quick-fix release skips the two-hour map test, and an update is built with one command.

## 2026-12-06 — The start window has Exit; before you enter the game its corner holds only the sound buttons, and they and Details respond.

## 2026-12-06 — Alt+T opens a tell with a box for the name and one for the words; Alt+R fills in whoever told you last, with a list of the others to pick from.

## 2026-12-06 — Offline play can go online from Game › Play online (also a click on the link mark); the guide's door, tell and palette pages say what the game really does.

## 2026-12-06 — Ambient sounds no longer blare: mountains, snow and dark forest were up to 20 dB louder than the rest; every bed now plays at one loudness.

## 2026-12-06 — F11 opens a small prompt to report a bug to the Indemma project; the guide and the Log say so.

## 2026-12-06 — Indemma now has a macOS build for Intel and Apple Silicon Macs, for testers: it is unsigned, so the first time open it from System Settings > Privacy & Security > Open Anyway.

## 2026-12-06 — Room sounds no longer pass through floors, rivers sound as one steady sound along their rooms, one distance curve sets loudness and dullness, and effects and notifications can be switched off

## 2026-12-06 — Rooms now sound of what their words describe, from where it is: streams, rapids and waterfalls, dripping water, forges, mines, creaking wood, bells and falling stones, louder as you walk up to them.

## 2026-12-06 — #audio {play|loop|stop|list|volume|mute|unmute}: start and control sounds from the command line, keys and #action bodies

## 2026-12-06 — A new report lists models nothing draws and the sides that draw one model nearly everywhere; fixes follow.

## 2026-12-06 — The newcomer guide is complete: 26 illustrated pages, each picture drawn in a traveller's-notebook style from the game itself, walk you through what Indemma is, how the world is drawn (instances, miniatures), the views, walking, the interface, the room card, the Log and Transcript, the built-in client, the stat panel's mode letters, palettes, doors, skills, inventory, shops, the maps, quick tells and MMapper; the views page sets a new Settings › Interface › New characters start in (high view, third person or first person) and the third-person mouse; later starts show the pages as a larger, easier-to-read slide show beside the start window.

## 2026-12-06 — Floors, mountain rock, ice and snow, weather and some kit rocks and leaves now load compressed for the graphics card: about 29 MB less video memory, with the mountain's maps in the high-quality format.

## 2026-12-06 — A newcomer guide on the start-up screen: on the first start it walks through 26 illustrated pages (what Indemma is, how the world is drawn, the controls, the built-in client) with the game's own settings on them and the data collection question asked once; later starts show the pages as a slide show beside the start window, and Game › Guide… opens them any time.

## 2026-12-06 — Casters face their target squarely with both hands raised (Spell_Double clips); self spells no longer throw; the spell glow sits between the hands

## 2026-12-06 — The world has a sound of its own: fields, woods, hills, mountains, marshes, caves and tombs each play their ambience, with crickets at night and rain over them, crossfading as you walk.

## 2026-12-06 — Each area now has its own music (Lewis Buckingham's), fading slowly from one area's track into the next; Settings > Sound sets the fade length.

## 2026-12-06 — Release builds ship with their shaders compiled ahead: a first start is a few seconds shorter, and later starts no longer stall on shader loads (worst frame 958 → 175 ms); the download grows by about 80 MB (PERF.39)

## 2026-12-06 — Graphics > Dynamic resolution (off by default): the render scale steps down a notch while the graphics card falls behind, and back up when it has room (PERF.24)

## 2026-12-06 — The launcher's Reset no longer reports its own log as not deleted on Windows.

## 2026-12-06 — The world is built by the new bake: the map is now kept as text in the project (data/map), and a small map edit rebuilds only what it touches. It is the same world, loaded from the bake's binary files (faster loads). Four wrong down exits are gone and the map's exit corrections are kept. Front stairs before spaces entered only up or down no longer depend on the land (FIX.927)

## 2026-12-06 — Spells now have one table (guild, level, school) and every cast, drawn or not, gives the sound engine its moments

## 2026-12-06 — A fresh overlay compile with unplaced keys no longer stops on a script error.

## 2026-12-06 — Spells now show their impact on the one struck: harm and dispel evil gather and burst round the target, colour spray, chill touch, smother, black breath and call lightning have their own looks, earthquakes shake dust from the floor and drop debris indoors, killing spells end bigger, and sanctuary, armour and shield glow faintly around whoever has them.

## 2026-12-06 — Spells now land with a visible impact: a fireball bursts and engulfs its target in muted flames, lightning flashes and crackles over the body, each magic missile dart flares as it strikes, burning hands licks flames over the target's front and shocking grasp jolts with sparks; casters turn to their foe and a broken cast fizzles away in a soft puff.

## 2026-12-06 — Spells now show restrained effects: light gathers in the caster's hand and the caster turns to its foe, a fireball flies as a glowing ball with a trailing tail and engulfs its target in muted flames, magic missile fires bright darts, burning hands throws a cone of fire onto the target, shocking grasp crackles at the touch, and broken casts fizzle or backfire.

## 2026-12-06 — Spells now show restrained effects: light gathers in the caster's hand, a fireball flies as a burning orb and engulfs its target in flames, magic missile fires bright darts, burning hands and shocking grasp have their own fire and crackle, and broken casts fizzle or backfire.

## 2026-12-06 — Spells now show effects: light gathering in the caster's hands, a burst when the spell goes off, a fizzle or backfire when it breaks, and their own looks for fireball, magic missile, lightning bolt, burning hands, shocking grasp and heal.

## 2026-12-06 — A dwarf casting a spell keeps a whole face: the mouth, chin and beard now turn with the head instead of twisting under it, on every body.

## 2026-12-06 — Settings has a Sound tab, and the row above the minimap has sound switches: mute, music, ambience and volume. Nothing plays yet; the area music comes next.

## 2026-12-06 — Arrows of ways up and down in caves no longer sit inside the rock or under its rim.

## 2026-12-06 — Ruined cottages, houses and cabins that were given a ruin model now show it instead of standing as bare floors.

## 2026-12-06 — Doors into small buildings and ruins standing on the land now hang inside their own doorway instead of as a full-size door in the open field beside them.

## 2026-12-05 — Choosing a body in the profile editor no longer freezes the window while shaders compile: the new figure appears once it is ready.

## 2026-12-05 — The launcher and the boot splash show the Indemma logo screen: the name, its tengwar and what the Quenya means

## 2026-12-05 — The launcher can reset to a fresh start (settings, profiles, caches; optionally the downloaded game)

## 2026-12-05 — Graphics settings have a "Dim when unused" row: a game window out of use draws 10 frames a second by default, 30, or every frame (Off).

## 2026-12-05 — Doors inside miniatures (towns and buildings drawn at a smaller scale) now show their leaves and secret covers instead of empty arches.
