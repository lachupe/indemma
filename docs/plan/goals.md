---
status: current
checked: 2026-12-10
---
# Current goals

The few things the project is finishing now, in the user's order (2026-12-02: "We want to stabilize, finish stale unfinished
topics and prepare for release, right? Stabilization has the highest priority"; confirmed "Ok" the same day). Every session
reads this at start (skill indemma-start-session). Only the user adds, drops or reorders a goal; the skill indemma-goals updates
the State and Next columns from measurements. The order inside every goal stays the user's (2026-11-25): "First finish the open
features. Then do bugfixes, tying in mapedits when they are connected. Then at the end do mapedits."

How the work is built (2026-12-02): every fix removes its bug class at the source, with one owner per fact in
[the registry](../contracts/facts.json) (ADR 0212); a ticket reaches the user only when its room changed and a picture
verifier passed it (FIX.791). The plan that ranks the work and names who does it: `<storage>/plan-1202/fable-next.md`.

| # | Goal | Done looks like | Tickets | Owner | State (measured; the date is in each cell) | Next |
|---|---|---|---|---|---|---|
| 1 | **Stabilize** (highest priority): the root causes of "flying rocks, no opening doors, double walls, flicker" removed at their source | FIX.791-800 closed, each with its check at 0 and pictures passed; the 152 map edits tied to them verified (closed or reopened); the user's acceptance page empty; open P0/P1 fixes at 0 or each with a recorded decision; the verifier map tier green | FIX.791-801, FIX.746, FIX.761; the P1 list less the ones "covered by" a root-cause ticket | coordinator; sessions per the table below | measured 2026-12-09: the bake package (edges in Python and the hunt's lanes) is on main, world-ef8060e4. Main's map tier: 57 of about 150 tests run, 13 red: 9 are tests whose made-up maps are never baked (one fixture entry in work), the rest real faults on the new bake (FIX.1019 ceilings under caps, FIX.974 rock edges, FIX.1020-1025). The client freeze is fixed (FIX.1010/1011). Before: FIX.792 (53,174 hanging pieces to 0), FIX.793 S1+S2a, FIX.796 steps 1-2, FIX.791 tool steps, FIX.800 steps 1-4, 6, 7a | main green on the map tier; then verify by class on the new bake (the 236 tickets in the hunt's fixed classes, then the 87 sides tickets) and close by class; FIX.951 B (a way under a taken-off model building) redone on main |
| 2 | **Finish the unfinished topics** (one at a time, beside goal 1 where they share its tickets) | each topic below passes the user's look and its tickets are closed | the list below | per topic | see the list | see the list |
| 3 | **Release track: prepare the release** (client side, beside goal 1 where it touches no world code; the user, 2026-12-04: "This is release train track. Performance, UI, Releases, testing online stuff, built in clients - all release tracks"). Includes blocked frame time under ~15 ms (PERF.50 and its slices; the user: "Frame time may be high, but blocked frame time must be below 15ms or so", "we shall place this topic higher on priority list") | a private test release installs and updates on Linux and on Windows (Wine first) | FIX.760, FEAT.238, PERF.50 (PERF.14, 3, 11, 18, 2, 20, 42, 45, 65), PERF.64, FIX.821, FEAT.442, FEAT.411, FEAT.456 (line engine), FEAT.575-579 (config tree, setup and editors, templates, slots, manual), FEAT.545, FEAT.588, FIX.1017, FIX.1012-1015, FEAT.585; closed 2026-12-09: FEAT.418, 424, 425, 426, 450; FEAT.457 superseded (ADR 0302) | Release train | measured 2026-12-09: two public releases, v0.0.1 and v0.1.0, with Linux, Windows and macOS builds, one signed manifest and a launcher archive per platform through the tag-driven CI. Client language: the powwow form stays (ADR 0302/0304/0305); config tree, templates and #quick in their gates. Start screens (one name, profile from the MUME login, details panel, guide dots) in their gate; the guide's slide rewrite has its words and 8 of 14 pictures. Draw cost (PERF.20/16/13/22/23/43): reading done, PERF.42 built, three probe runs decide the rest. PERF.18 and PERF.2: branches unmerged since 2026-12-06/08 | the user's word on FIX.760 and FEAT.238; the config tree in an exported build, then setup and editors (FEAT.576); the start screens and the guide landed; the draw-cost probes on the landed bake; then PERF.50 |
| 4 | **Fast loop: bake in minutes, tests in a minute** (the user, 2026-12-05: "Would bake run 3 mins instead of 43, would tests run 1 min instead 5. There would be no waiting time"; agreed the same night with "one number per item"); 2026-12-09: "Every step is SINGLE, every step is RESUMABLE", "This is a MUST", "Partial results have to be extended, not thrown out") | a small map edit bakes in minutes (only changed rooms and their neighbours); a release bake starts no Godot; steps hand over only through the piece store; the pack holds the game's binaries only; every step runs and resumes alone by name; a replay with unchanged inputs takes seconds; a failed landing resumes at the failed step; a scene test Godot starts in ~10 s; a gate takes a few minutes; every landing on this goal names the number it moved | FEAT.586 (P0), PERF.79, PERF.80, PERF.76, PERF.77, PERF.78, PERF.2, PERF.58, PERF.59; start-up: PERF.51; FIX.914 | bake: Bake reshaping; landing resume (PERF.80): Tools; map tests (PERF.58, PERF.59): coordinator worker | measured 2026-12-09 (package huntbake): store and keys, the split and edges in Python are on main. Bake 48 min cold, 27 min on a resume with unchanged inputs; six Godot steps left (about 16 min); layout.json is 135 MB, over the store's limit, and stays out of the pack. The landing took a day because each small red restarted it from preflight. A map test's Godot peaks at 10-15 GB, so the map tier runs one test at a time | FEAT.586 slice 1 (the layout as store pieces, the binary export at the end); PERF.79 (a replay in seconds); PERF.80 (resume at the failed step); PERF.58/59 mechanics landed |

## The unfinished topics (goal 2)

Each joins the root-cause ticket that removes its cause; a group closes when its tickets and its own map edits do.
The user, 2026-12-10, on the proposal of 2026-12-09: "Yes, please, merge into groups. Make sure we do not loose tickets there."
and "Then, when land shader and/or Performance topics finish, we will start a session to work on this unfinished tickets."
Seven groups; each keeps the old topics' words and tickets in bold under its name. Old GPUs and Old kits moved to the release
track (goal 3) below; Players' finds waits as a later row.

| Group | What is still open (the former topics in bold) | Tickets | Who |
|---|---|---|---|
| Caves | **Caves**: ways up and down steps 3-7 (beside pairs under rock, supports, openings on land, arrival, the census as the gate); flicker and torn lids; light; **Cave slopes as ways**: caves whose way down or up to a neighbour is a slope, not a hole (the user, 2026-12-03: "Caves supporting downward and upward slopes as down exits to the neighbour rooms?"); **Cave variety and roughness**: more decor and shape variation, rougher walls ("currently they are very smooth", the user, 2026-12-03); hewn drawn as hewn | FIX.795, FIX.796 steps 3-4, FIX.954 (landed, to verify); FIX.795 steps 3-7; FEAT.453, FIX.816 | Caves; UI Fixes (roughness) |
| Walls and miniatures | **Walls and miniatures**: one owner per stretch of side (S3), the closed-side check for mouths and frames; miniatures' walls and ground | FIX.793 S3, FIX.799, blocks B6/B7 folded into FIX.793 | Cities |
| Exits and secrets | **Exits and secrets**: every exit and secret drawn where the map has it, covers that go when discovered, no closed side over a through-way (the user asked 2026-12-03: "Exits and secrets in general?"); **Doors**: the cover of a secret way goes away as soon as it is discovered (the user, 2026-12-02); a door drawn where the map has one, its leaf swung by its state; one key for "discovered" and "open" | FIX.794, FEAT.155, FIX.663; FIX.794 (bake side: Cities; the game's one leaf drawer: Caves) | Cities, Caves |
| Houses | **Houses**: **The look up close (the user, 2026-12-03: "I think it is very important to improve the looks when zoomed in")**: the near rule (a house fills its plot, height by storeys, door by folk) and the models measured, before the in-place buildings; one model chooser (house_waves folded in); far away the buildings follow the trees (landed); **Storey height by culture**: hobbits small, trolls huge (the user, 2026-12-02), replacing the fixed storey that holds trolls to 4.3 m | FEAT.271, FIX.797 (step 3, size slices 2-4), ADR 0215; FEAT.455 | unassigned (FIX.797 step 3 open; FEAT.455 after goal 1's walls) |
| Landmarks and special places | **Models**: a building's model chosen by its words and the hand, not a hash; hand models drawn; FEAT.393's design; **Cities as icons**: Bree hill (a FIX.798 case); Rivendell's valley | FIX.797 (visible part first: steps 4+3, then 5+7); FEAT.200, MAPEDIT.903, FIX.308 | unassigned (FIX.797 owner to name; cities paused until FIX.798) |
| Terrain and land | **Terrain and land**: heights against the words (summits, flat hills, Bree hill), hand heights held, cliffs drawn; **Land textures**: gravel, paths and other ground the words name, mixed with the land (the user asked 2026-12-03: "Land textures? (gravel, any others?)"); **World scale**: a landscape scale outdoors, scale classes underground (the user asked 2026-12-03: "World scale in general?") | FIX.798 steps 4+5, then 2+3; FEAT.269, MAPEDIT.1197; roadmap "Later: land cover"; FEAT.104 | UI Fixes (FIX.798); land textures and world scale to plan |
| Sound | **Sound**: the whole sound and music topic in the user's order (2026-12-06: "Start with simple refinement, then fable review, then introduction of the basic sound system ... Do this as directional sound. Sounds have sources, esp in fps"): FEAT.454 concept, a Fable review, then the engine with Settings > Sound and the strip over the minimap, zone music, beds by room/subzone/biome, room-word sounds, fight and world sounds from their sources. 2026-12-09: "We need sounds for skills, for riding, for walking (on different terrain), echo for that etc. I added a request for smiths, shops, city ambients etc. Undead sounds". State 2026-12-10 (hand-over of the Spells and sounds session; the full one is handover_soundsspells.md beside the checkouts). On main: the engine, zone music, beds, room-word sounds, fight, voice, spell, step and interface sounds, tell sounds, echo, cave and dark-forest one-shots; FEAT.529-532, 542, 552 closed on the user's word ("You can close sound tickets, i will be testing in the game later"). With the Coordinator, to land in this order: feat/spell-touches-581 @ bef17fea31 (place ambience, mob cries, skill sounds and the bow shot, spell touches), feat/elbereth-cry-581 @ 7bce7eb78f (the cry of dispel evil), fix/sound-review-notes @ 395e6bb39f, feat/land-stingers-553 @ 5d26c1af02 (one-shots for fields, forest, hills, marsh, shores, towns; its Godot gate not yet run). Next: a listening list for the user's first live session (nothing was heard in a game yet), fixes from it as one branch, then FEAT.553's weather filter and switches, more mob voices and skills, a crossbow's own release. Open with the user: may credited (CC-BY) recordings be used where no free one exists (owl, frogs, stables, a town bell). Open: the strip panel. Music: Freyja approved the use of her music (the user, 2026-12-09); bburns' approval is to be checked in the GitHub issue (ADR 0274 still says alpha only) | FEAT.454 (concept), FEAT.528 (engine; strip panel open), FEAT.529-532, FEAT.535 (done), FEAT.542, FEAT.550, FEAT.552 (on main); FEAT.564, FEAT.551, FEAT.584, FEAT.581, FEAT.553 slice 2 (with the Coordinator); FEAT.544 (next) | Spells and sounds; Sounds |

### Release track parts of the former topics (goal 3)

| Part | What is still open | Tickets | Who |
|---|---|---|---|
| Old GPUs | the release starts on the lowest bar (Intel MacBook Pro, Radeon Pro 5300M, ADR 0292) and a first start picks safe settings by itself. Landed: start log, Minimum by adapter, safe start, bounded land bake, launcher Graphics panel, warm-up only what a start needs; decisions ADR 0298. In their gates 2026-12-09: the first start's pick from a hardware table (FEAT.573), the start ladder with the land bake's two-trip rule (FEAT.565, FIX.1002), no GPU readbacks on the room build (FIX.1001). Open: proof on the tester's Mac with the next release (the list is in FIX.996; FEAT.556 closes with it), the start record and crash reporting (FEAT.567), start smokes on software drivers (FEAT.568), the minimum-spec text (FEAT.569), symbols per release build (FEAT.570), the plain land (FEAT.566); the land within 16 texture inputs on every renderer (ADR 0293, PERF.62): the small land shader is at 22 on Vulkan, 19 once slices 2 and 3 land, 16 with the far levels from the bake and the regions' rock; plan `docs/plan/hardening-old-gpus-draft.md` | FIX.996, FEAT.556, FIX.1001, FIX.1002, FEAT.565, FEAT.566, FEAT.567, FEAT.568, FEAT.569, FEAT.570, FEAT.573, PERF.62, FEAT.472, FEAT.473, FEAT.504 | mume-d6; FEAT.566 and PERF.62: Land shader; FEAT.570: Release train |
| Old kits (one cleanup ticket) | retire Kenney and Quaternius: 14 groups still drawn, 190 MB of dead files | FEAT.399 | paused |

### Later

| Part | What is still open | Tickets | Who |
|---|---|---|---|
| Players' finds | apply the gathered examines, looks and exits | FEAT.406 | later |

## Tracks led by a session (2026-12-12)

The user, 2026-12-12: "Add new topics to the status board: Performance track, UX & UI track, Bake reshaping track".

| Topic | What is open | Tickets | Who |
|---|---|---|---|
| **Performance track** | the room build: the fill's pace, props one item per piece, placement on plan workers, hanging props, batched props, the next place prepared, the Windows 4x cause (docs/plan/room-build-track.md); after the bake split | PERF.99, PERF.100, PERF.102, PERF.103, PERF.104, PERF.105, PERF.106, PERF.107 | mume-2f (room build); the laptop implements |
| **UX & UI track** | Neon's six tracks: 1 looks, 2 HUD, 3a fight stack, 3b double-click walk, 4 inventory and sheet, 5a settings, 5b multi-line blocks and the manual, 6 the line engine | FEAT.434, FEAT.456, FEAT.579, FEAT.592, FEAT.593, FEAT.595, FEAT.596 | Neon (lead); the laptop; the release baker |
| **Bake reshaping track** | every step reads only its own input folder and writes only its own output folder (landing 2, feat/step-folders-int); the step-folder bake | FEAT.586, FIX.1109, PERF.79, PERF.80 | Bake split session |

## Bake and tooling track

The user, 2026-12-10: "Take all bake tickets and place them in an extra track. Do not mix them with the rest of FIX'es, PERF or
feature tickets." Its 191 open tickets (the bake and its speed, landing, gates and tests, the store and machines, process, docs
and the registry: nothing a player notices directly) are listed in [the bake track](bake-track.md), apart from the groups
above. Goal 4 (fast loop) draws its work from it. A bug a player can see stays with its group even when its fix is in the bake.

## Tools track (hand-over of the Tools session, 2026-12-10)

The user, 2026-12-10: "i got to reduce the amount of sessions and set back to opus. Write your handover to the goals i
guess. As your track update". The Tools session (also "Release train" on the test machine) ends here; whoever takes a
row below starts from this section, the tickets it names and `tools/status.py notes tools`.

| Part | State on main (measured 2026-12-10, main 7617d5bd21) | Next, in order | Tickets |
|---|---|---|---|
| **Status board** (the user, 2026-12-09: "I keep bugging coordinator, single sessions, everyone around with one and the same question - Where are we at?") | Built and in use on the test machine: the state store (private repository indemma-status beside the checkout), events written by the gate, the hand-over check, the stage command, the queue and the landings; `tools/status.py board, lost, say, inbox, ack, note, notes, page`; three session hooks in the settings of the folder the sessions start in; the page (machines with load, memory, disk, Godot slots and what occupies them; what waits on the user; tickets by phase; tracks and topics that open into tickets; the landing glass; sessions; landings with changelog lines; a Refresh button, a 15-second reload, an alert when commands wait while slots are free). The page runs as the job `status-page` on 127.0.0.1:8583 from the main checkout and does not restart by itself after a reboot | 1. the user's answer on the topic list (below), then topics as records and a topic field on every open ticket, goals and roadmap generated; 2. the live fields out of the ticket records; 3. messages on the page and a waker for idle sessions; 4. the page's buttons (answer a question, ack, land, clean up); 5. a host that is not the test machine alone, then phone access (the user: ssh with a key from an Android phone, Termux; they still send the public key); 6. the skill. Not confirmed: the edit machine's setup (steps are in the channel), which sessions ran `hello` | FEAT.583 (manual: docs/manual/status-board.md, ADR 0306) |
| **Landing and slot tools** (goal 4's landing side; the user: "Every step is SINGLE, every step is RESUMABLE", "This is a MUST") | Landed 2026-12-10: a waiter that fits starts past one the memory rule refuses (FEAT.591 slice 1). Read, not built: how a package resume replays its steps (tools/land_package.sh, tools/land.sh) | No landing-tool change while a package runs. Then: 1. PERF.82 (a landing imports only when needed; a text-only landing waits for no slot) as PERF.80's first slice; 2. PERF.80 (each package step records what it ran on; a resume skips what its fix did not touch; the full gate once per package tree; proof: a dry package with a planted red); 3. FIX.1038 (a red main shares does not block a branch's gate; named tests run alone), handed over as docs/gate-shared-red-ticket; 4. FIX.1037 (a slot-taking run wrapped in a slot stalls the queue; leftovers of ended processes); 5. FEAT.591's lanes, after the user decides the lanes and their sizes | PERF.80, PERF.82, FIX.1037, FIX.1038, FEAT.591 |
| **Readings (gr-1)** | The group reading and its use in the reading layers and props are on main (FEAT.225, FEAT.531, FEAT.563 slice 1). The group sound points belong to the Spells and sounds session since 2026-12-09 (the user: "Hand this dats and wish to sound session") | FEAT.582 in a session of its own: prop shopping list, curator cards, 33 height cases, and the Emyn canyons under the forest floor where the descriptions say where they run (the user's answer is in the ticket) | FEAT.582 |
| **Release track** (goal 3's row holds the state) | Five release tickets closed on 2026-12-09 | the user's word on FIX.760 (the launcher's self-update on a real Windows machine) and FEAT.238 (the font look); the macOS install check on CI | FIX.760, FEAT.238 |

Waiting on the user from this track: the topic list; the lanes of FEAT.591; FIX.760; FEAT.238; the phone's public key; 25
tickets for a look and 15 blocked on a decision (the page's "Waits on you"). The user's answers of 2026-12-09 that other
sessions must act on: FEAT.434 (the list is called Inventory, no one-at-a-time layout, a waiting action never blocks the
game and Escape cancels it, hit points to the bottom of the sheet) and FIX.934 (a rule-chosen house model that does not
fit is not put).

The topic list proposed to the user on 2026-12-09, not yet answered: Caves takes in "Cave slopes as ways" and "Cave
variety and roughness"; "Models" becomes "Landmarks and special places" and takes in "Cities as icons"; "Exits and
secrets" takes in "Doors"; Houses takes in "Storey height by culture"; "Terrain and land" takes in "Land textures"; "Old
kits" becomes one cleanup ticket under the release track. Stabilize stays a track that every fix and map edit belongs to
unless a topic claims it.

## UX/UI track (hand-over of the UX/UI session, 2026-12-10)

The user, 2026-12-10: "write a topic handover or update in the goals file and we will archive this session" and "We have
the goals file in the repo, append the state of the track in that file". The UX/UI session ends here; whoever takes a row
below starts from this section and the tickets it names (FEAT.492's Handoff above all).

| Part | State (measured 2026-12-10, main 1cf23394fd) | Next, in order | Tickets |
|---|---|---|---|
| **Start screens and profiles** (the user, 2026-12-09: "There is one name - mume name."; "Mume character should be linked with profile. Mume characters data should be base for the profile") | Not on main: in the night's package (pkg15bake) as branch feat/guide-words with its two follow-ups (fix/wide14-inventory-capture, fix/profile-facts-rows). One name and no Role column; the start-up details on top at the right; the guide's dots go back; a MUME login always plays a profile made from MUME's race, side, class and sex (MUME's Char.StatusVars sends `sex` since 2026-12-09). Tests green alone; never tried against live MUME | after LANDED: one login with Idwar to prove the profile rule (the user, 2026-12-10: "Login idwar now, if you need"; tell them right before and after); then remove the worktrees and branches. The details' checks sit in startup_monitor_smoke, red on main for another reason (Bug Fixes has it) | FIX.1012, FIX.1013, FIX.1014, FIX.1015, ADR 0307, ADR 0309 |
| **The guide** (the user, 2026-12-09: "I'd like to see the new pages, with new pictures") | Not on main: the same package. 29 pages rewritten after the user's review, every page with a picture; the room card no longer lists a mount another rides. Three pictures are drawn diagrams and three pages keep old screenshots | follow-up pictures from the laptop's ten staged captures (`<storage>/shots/guide585/`, drawn with `<storage>/guide-585/render4.py`; `tools/guide_capture.gd` stages the scenes, screenshots by SHOT ORDER to the laptop); the shop page waits for a filled Shop window; two key lines change with Builtin Client's FIX.1017 | FEAT.585, FIX.1016 |
| **Palettes** | On main since 2026-12-09: three palettes with cards in the guide and in Settings | the user has not looked in the game; noted, no ticket: the cards in Settings are small and "Reset palette" stands oddly | FEAT.493 |
| **Group manager** (the user, 2026-12-09: "up to 4 more people in a very small version and the rest may be as simple minimal 3 lines hp, mana, moves"; "new member HAVE to be enabled to appear on the screen"; "Not only on the screen, on minimap, on main view etc") | Branch feat/group-view-492 (not handed over): `GroupView`, the one owner of how a member is shown, with its rule test green; nothing drawn from it yet. MUME shares group data automatically: nothing to enable | as ONE branch: the frames draw from GroupView (today's cards across the top and the roster go), the minimap and main-view marks follow it, the Group window, registry row and ADR | FEAT.492 |
| **News reader; player-made HUD values** (the user, 2026-12-09: "Reader of the news posts?", "blinded mobs counter?") | Tickets only | the user's word on the places (two more `#show` zones, a row of gauges) before any build; the command side is Builtin Client's | FEAT.589, FEAT.590 |

Waiting on the user from this track: nothing but the look at the guide's pages and the palettes once they are in the
game.

## Important fixes

Generated, never kept by hand: `python3 tools/task_index.py list --kind=fix --priority=P0` and the fixes a goal row names.

## Not goals now

New topics, side quests and ideas become tickets (P3 unless the user says otherwise) and wait; see the roadmap's "Later".
Deferred on 2026-12-02 (Fable's plan, section 5): water, growth, the model-file migration, the old kits, cave mouths' span copy,
Rivendell, PERF other than PERF.50 and its slices (moved into goal 3 on 2026-12-04), the 388 map edits tied to no root cause, and all P2.
