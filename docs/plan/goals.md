---
status: current
checked: 2026-12-15
---
# Current goals

Use `tools/status.py brief [ID]` for priority order and matching topics. Only the user changes goals or
their order. The indemma-goals skill updates State and Next from measurements. Within each goal,
finish open features first, then fixes with their related map edits, then the remaining map edits.

After bake reshaping, finish the outstanding topics and required textures and reduce active fixes and map
edits to zero by shared root cause. Use the existing backlog rules in [ADR 0370](../adr/0370-route-new-bugs-and-map-edits-by-the-evidence-needed.md).
Keep an individual outcome for every affected ticket.

The table owns order and ticket membership. State and owner are dated observations. Check the board and ticket
before acting. Each fix addresses a cause at its [owner](../contracts/facts.json). Use the [verification rules](../agents/issue-tracker.md)
for visual work, test proofs and user decisions.

| # | Goal | Done looks like | Tickets | Owner | State (measured; the date is in each cell) | Next |
|---|---|---|---|---|---|---|
| 1 | **Stabilize** (highest priority): resolve floating rocks, doors that fail to open, duplicate walls and flicker at their source | FIX.791-800 closed, each with its check at 0 and pictures passed; the 152 map edits tied to them verified (closed or reopened); the user's acceptance page empty; open P0/P1 fixes at 0 or each with a recorded decision; the verifier map tier green | FIX.791-801, FIX.746, FIX.761; the P1 list less the ones "covered by" a root-cause ticket | coordinator; sessions per the table below | measured 2026-12-14 (records on main): 6 of 13 named tickets final; 5 open and 2 at gate. The new baseline landed as f7581593a2. | Verify the affected root-cause classes and tied room edits; coordinator. |
| 2 | **Finish the unfinished topics** (one at a time, beside goal 1 where they share its tickets) | each topic below passes the user's look and its tickets are closed | the list below | per topic | measured 2026-12-14 (records on main): 7 groups, 36 distinct named tickets; 16 final and 20 still active. The group rows retain their scope and membership. | Verify the landed root-cause work and tied edits after the baseline; coordinator. Each group closes only on its recorded acceptance. |
| 3 | **Release track: prepare the release** (client work can proceed alongside stabilization where it touches no world code). Includes performance, UI, online testing, built-in clients and releases. Target under 15 ms blocked frame time (PERF.50). | a private test release installs and updates on Linux and on Windows (Wine first) | FIX.760, FEAT.238, PERF.50 (PERF.14, 3, 11, 18, 2, 20, 42, 45, 65), PERF.64, FIX.821, FEAT.442, FEAT.411, FEAT.456 (line engine), FEAT.575-579 (config tree, setup and editors, templates, slots, manual), FEAT.545, FEAT.588, FIX.1017, FIX.1012-1015, FEAT.585; closed 2026-12-09: FEAT.418, 424, 425, 426, 450; FEAT.457 superseded (ADR 0302) | Release train | measured 2026-12-14 (records on main): 13 of 36 named tickets final (one superseded); 12 open, 4 at gate and 7 at shots. v0.2.2 is published; no new publication authorized. | Reconcile remaining release tickets with landed work and verification evidence; release track through coordinator. |
| 4 | **Fast loop: bake in minutes, tests in a minute**. Target a three-minute bake and one-minute tests. Report one measurement per item. Each step runs independently and resumes from partial results. | a small map edit bakes in minutes (only changed rooms and their neighbours); a release bake starts no Godot; steps hand over only through the piece store; the pack holds the game's binaries only; every step runs and resumes alone by name; a replay with unchanged inputs takes seconds; a failed landing resumes at the failed step; a scene test Godot starts in ~10 s; worker feedback targets one minute including queue time, with a few minutes for the landing gate. Every landing on this goal names the number it moved | FEAT.586 (P0), PERF.79, PERF.80, PERF.76, PERF.77, PERF.78, PERF.2, PERF.58, PERF.59; start-up: PERF.51; FIX.914, FIX.1168, FIX.1170, PERF.120, FEAT.591 (proposal) | bake: Bake reshaping; landing resume (PERF.80): Tools; map tests (PERF.58, PERF.59): coordinator worker | 2026-12-15, 1 of 15 listed tickets final. The worker gate took 33 s for the cart edit. Under contention the gate on a7abb73418 took 225 s with 156 s waiting for compilation. Both map changes await verification. | The bake owner and coordinator measure the resumed bake. For [fast-loop tests](fast-loop-tests.md), reproduce the scratch alert on a disposable board. |
| 5 | **Performance track** (the user, 2026-12-12) | Network and transcript first, nearby scenery complete promptly. [Streaming order](room-build-track.md#runtime-streaming) | PERF.99, PERF.100, PERF.102, PERF.103, PERF.104, PERF.105, PERF.106, PERF.107, PERF.111 (visible prop priority), PERF.112 (fair frame budgeting), PERF.113 (native tile decoding), PERF.115 (tour spawn verification), PERF.116 (release delay and streaming trace), PERF.117 (terrain and side jobs), PERF.118 (model read-ahead and reuse) | Performance track, coordinated with Bake reshaping | Visible props and native tile decoding landed at 2133fd5f96. Adaptive play pacing and release traces landed at f0abedf036. The earlier Bree pair measures arrival on the previous runtime. | Fair scheduling, then smaller terrain and side jobs, then predictive model reuse. Compare nearby completion with command and text latency on matching data. |
| 6 | **UX & UI track** (the user, 2026-12-12) | Neon's six tracks landed and seen by the user | FEAT.434, FEAT.456, FEAT.579, FEAT.592, FEAT.593, FEAT.595, FEAT.596, FEAT.597, FEAT.619 | Neon (lead); the laptop; Codex | measured 2026-12-14 (records on main): 0 of 8 original tickets final; 7 at shots and FEAT.597 at gate. UI landings are recorded, but these ticket records have not reached final status. | Reconcile FEAT.597 copy/reset with the landed UI, then verify and accept the landed UI tickets; coordinator, using recorded UX handovers. |
| 7 | **Bake reshaping track** (the user, 2026-12-12) | Python steps read and write pieces in the store, resume independently and recompute only what an edit reaches. Only final exporters write files. The game reads binary only (ADR 0328). | FEAT.586, FEAT.598, FEAT.599, FEAT.600, FEAT.601, FEAT.602, FEAT.603, PERF.110, FEAT.604, FEAT.605, FEAT.606, FEAT.607, FEAT.517, PERF.79, PERF.80, FIX.1109, FIX.1138, FEAT.615, FEAT.616, FIX.1139, FIX.1140, FEAT.617, FIX.1141, FIX.1142, FEAT.618, PERF.114, PERF.121, PERF.122, PERF.123, PERF.124, PERF.125 | Bake reshaping | Two private warm room moves passed through verification in 171 and 225 seconds. Both undos restored all 80 files. [Queue follow-up](bake-track.md#queue-follow-up) lists gaps and tests. The found audit branches remain held. | Check unchanged release replay and the first room-tile upgrade, then measure each remaining source of broad work. |
| 8 | **Improving visuals track** (the user, 2026-12-13) | AgX + bloom + SSAO/SSR + sky ambient + aerial haze live on Forward+, warm town lamps and glowing windows at dusk/night, PBR roughness/specular in `palette.gdshader`, grounded Bree facades/props, organic ground macro-variation, and oblique town framing. [Advanced graphics epic](../tasks/backlog/features/FEAT.624.md) starting with lighting and shadows | FEAT.609, FEAT.610, FEAT.611, FEAT.612, FEAT.613, FEAT.614, FIX.1156, FEAT.624, FEAT.625, FEAT.626, FEAT.629, FEAT.630, FEAT.632, FEAT.634, FEAT.259, FEAT.260 | Visuals session | measured 2026-12-14 (records on main): 0 of 6 named tickets final; all 6 at shots. Visual changes have landed with the bake deferred; acceptance is still outstanding. | Verify the affected whole rooms on the completed baseline and record acceptance; coordinator. |

## The unfinished topics (goal 2)

Each joins the root-cause ticket that removes its cause; a group closes when its tickets and its own map edits do.
Keep all associated tickets when grouping topics.
Seven groups; each keeps the old topics' words and tickets in bold under its name. Old GPUs and Old kits moved to the release
track (goal 3) below; Players' finds waits as a later row.

| Group | What is still open (the former topics in bold) | Tickets | Who |
|---|---|---|---|
| Caves | **Caves**: ways up and down steps 3-7 (beside pairs under rock, supports, openings on land, arrival, the census as the gate); flicker and torn lids; light; **Cave slopes as ways**: caves whose way down or up to a neighbour is a slope, not a hole (the user, 2026-12-03: "Caves supporting downward and upward slopes as down exits to the neighbour rooms?"); **Cave variety and roughness**: more decor and shape variation, rougher walls ("currently they are very smooth", the user, 2026-12-03); hewn drawn as hewn | FIX.1173 (single-room entrances), FIX.795, FIX.796 steps 3-4, FIX.954 (landed, to verify); FIX.795 steps 3-7; FEAT.453, FIX.816 | Caves; UI Fixes (roughness) |
| Walls and miniatures | **Walls and miniatures**: one owner per stretch of side (S3), the closed-side check for mouths and frames; miniatures' walls and ground | FIX.1174 (miniature wall visibility), FIX.793 S3, FIX.799, blocks B6/B7 folded into FIX.793; the Pony moved to Houses (the user, 2026-12-16) | Cities |
| Exits and secrets | **Exits and secrets**: every exit and secret drawn where the map has it, covers that go when discovered, no closed side over a through-way (the user asked 2026-12-03: "Exits and secrets in general?"); **Doors**: the cover of a secret way goes away as soon as it is discovered (the user, 2026-12-02); a door drawn where the map has one, its leaf swung by its state; one key for "discovered" and "open" | FIX.794, FEAT.155, FIX.663; FIX.794 (bake side: Cities; the game's one leaf drawer: Caves) | Cities, Caves |
| Houses | **Houses**: **The look up close**: the near rule (a house fills its plot, height by storeys, door by folk) and the models measured, before the in-place buildings; one model chooser (house_waves folded in); far away the buildings follow the trees (landed); **Storey height by culture**: hobbits small, trolls huge (the user, 2026-12-02), replacing the fixed storey that holds trolls to 4.3 m | FIX.1172 and MAPEDIT.1450 (the Pony as five Bree town rooms, no model shell, no miniature: the user, 2026-12-16), FEAT.633 (Bree house kit), FEAT.271, FIX.797 (step 3, size slices 2-4), ADR 0215; FEAT.455 | unassigned (FIX.797 step 3 open; FEAT.455 after goal 1's walls) |
| Landmarks and special places | **Models**: a building's model chosen by its words and the hand, not a hash; hand models drawn; FEAT.393's design; **Cities as icons**: Bree hill (a FIX.798 case); Rivendell's valley | FIX.797 (visible part first: steps 4+3, then 5+7); FEAT.200, MAPEDIT.903, FIX.308 | unassigned (FIX.797 owner to name; cities paused until FIX.798) |
| Terrain and land | **Terrain and land**: heights against the words (summits, flat hills, Bree hill), hand heights held, cliffs drawn; **Land textures**: gravel, paths and other ground the words name, mixed with the land (the user asked 2026-12-03: "Land textures? (gravel, any others?)"); **World scale**: a landscape scale outdoors, scale classes underground (the user asked 2026-12-03: "World scale in general?") | FIX.798 steps 4+5, then 2+3; FEAT.269, MAPEDIT.1197; roadmap "Later: land cover"; FEAT.104 | UI Fixes (FIX.798); land textures and world scale to plan |
| Sound | **Sound**: the whole sound and music topic in the user's order (2026-12-06: "Start with simple refinement, then fable review, then introduction of the basic sound system ... Do this as directional sound. Sounds have sources, esp in fps"): FEAT.454 concept, a Fable review, then the engine with Settings > Sound and the strip over the minimap, zone music, beds by room/subzone/biome, room-word sounds, fight and world sounds from their sources. 2026-12-09: "We need sounds for skills, for riding, for walking (on different terrain), echo for that etc. I added a request for smiths, shops, city ambients etc. Undead sounds". [Sound review, evidence and work queue](sound.md). **State 2026-12-15** — On main the engine, area music, room beds and points, place loops, stingers, reverb, combat, mob voices, steps, skills, spells including the Elbereth cry and mix touches, interface and tell cues work in part. Four fixes landed through 0d93293147 for incoming spell direction, alert priority, reaction sounds and scheduled playback. FIX.1161 (spell outcomes and reset) isolates notifications from spell filtering and resets the mix on disconnect. Black breath has a confirmed hit. Darkness and hold still lack specific success reports upstream. Live listening, the strip and content gaps remain open. FIX.1162 (asset resolution) frees failed playback slots and limits commands to four one-shots and four loops including pending loads. FIX.1163 (world direction) keeps named bearings, follows open exits and updates distance and reverb with the listener. FIX.1166 (pack coverage and mix) verified all promised recordings and measured the stereo route. **Next** — Listen for masked steps, the smithy, incoming spells, tells and repeating shop sounds before tuning. Indoor tone and rustling still lack recordings. | FEAT.454 (concept), FEAT.528 (strip), FEAT.529-532, FEAT.535, FEAT.542, FEAT.552 (closed), FEAT.550 (actions), FEAT.564 (places), FEAT.551 (mobs), FEAT.584 (skills), FEAT.581 (touches), FEAT.553 (stingers), FEAT.544 (overrides), FEAT.456 (line rules), FIX.1158 (player roles), FIX.1159 (voice admission), FIX.1160 (reaction routing), FIX.1161 (spell outcomes and reset), FEAT.117 (local darkness after a missed cast), FIX.1162 (asset resolution), FIX.1163 (world direction), FIX.1164 (scheduled playback), FIX.1165 (test ownership), FIX.1166 (pack coverage and mix) | Spells and sounds, Sounds |

### Release track parts of the former topics (goal 3)

| Topic | What is still open | Tickets | Who |
|---|---|---|---|
| Old GPUs | the release starts on the lowest bar (Intel MacBook Pro, Radeon Pro 5300M, ADR 0292) and a first start picks safe settings by itself. Landed: start log, Minimum by adapter, safe start, bounded land bake, launcher Graphics panel, warm-up only what a start needs; decisions ADR 0298. In their gates 2026-12-09: the first start's pick from a hardware table (FEAT.573), the start ladder with the land bake's two-trip rule (FEAT.565, FIX.1002), no GPU readbacks on the room build (FIX.1001). Open: proof on the tester's Mac with the next release (the list is in FIX.996; FEAT.556 closes with it), the start record and crash reporting (FEAT.567), start smokes on software drivers (FEAT.568), the minimum-spec text (FEAT.569), symbols per release build (FEAT.570), the plain land (FEAT.566); the land within 16 texture inputs on every renderer (ADR 0293, PERF.62): the small land shader is at 22 on Vulkan, 19 once slices 2 and 3 land, 16 with the far levels from the bake and the regions' rock; plan `docs/plan/hardening-old-gpus-draft.md` | FIX.996, FEAT.556, FIX.1001, FIX.1002, FEAT.565, FEAT.566, FEAT.567, FEAT.568, FEAT.569, FEAT.570, FEAT.573, PERF.62, FEAT.472, FEAT.473, FEAT.504 | mume-d6; FEAT.566 and PERF.62: Land shader; FEAT.570: Release train |
| Old kits (one cleanup ticket) | retire Kenney and Quaternius: 14 groups still drawn, 190 MB of dead files | FEAT.399 | paused |

### Later

| Topic | What is still open | Tickets | Who |
|---|---|---|---|
| Players' finds | apply the gathered examines, looks and exits | FEAT.406 | later |

## Bake and tooling track

[The bake track](bake-track.md) groups work on baking, landing, gates, tests, storage, machines,
documentation and the registry separately from the player-facing groups
above. Goal 4 (fast loop) draws its work from it. A bug a player can see stays with its group even when its fix is in the bake.

## Tools and UX topics

The [December 10 handoffs](../history/track-handoffs-2026-12-10.md) preserve original requests and measurements.
Follow each ticket for current work and the board for pending answers.

| Topic | Tickets |
|---|---|
| Session workflow | FIX.1155, FEAT.621, FEAT.627 |
| Test fixtures | FIX.1089 |
| Fast-loop tests | FIX.1170, PERF.120, FEAT.591 (proposal), PERF.80, PERF.58, PERF.59 |
| Agent efficiency | FEAT.622 |
| Status board | FEAT.583, FEAT.608, FEAT.620, FIX.1167, FIX.1169 |
| Landing and slot tools | PERF.80, PERF.82, PERF.119, FIX.1037, FIX.1038, FEAT.591 |
| Readings (gr-1) | FEAT.582 |
| Agent evaluations | FEAT.623 |
| Release checks | FIX.760, FEAT.238 |
| Start screens and profiles | FIX.1012-1015 |
| Guide | FEAT.585, FIX.1016 |
| Palettes | FEAT.493 |
| Group manager | FEAT.492 |
| News reader and player HUD values | FEAT.589, FEAT.590 |

## Important fixes

Generated, never kept by hand: `python3 tools/task_index.py list --kind=fix --priority=P0` and the fixes a goal row names.

## Not goals now

New topics, side quests and ideas become tickets (P3 unless the user says otherwise) and wait; see the roadmap's "Later".
