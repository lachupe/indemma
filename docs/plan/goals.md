---
status: current
checked: 2026-12-15
---
# Current goals

The few things the project is finishing now, in the user's order (2026-12-02: "We want to stabilize, finish stale unfinished
topics and prepare for release, right? Stabilization has the highest priority"; confirmed "Ok" the same day). Use `tools/status.py brief [ID]` for the order and matching topics. Only the user adds, drops or reorders a goal; the skill indemma-goals updates
the State and Next columns from measurements. The order inside every goal stays the user's (2026-11-25): "First finish the open
features. Then do bugfixes, tying in mapedits when they are connected. Then at the end do mapedits."

The table owns order and ticket membership. State and owner are dated observations. Check the board and ticket
before acting. Each fix addresses a cause at its [owner](../contracts/facts.json). Use the [verification rules](../agents/issue-tracker.md)
for visual work, test proofs and user decisions.

| # | Goal | Done looks like | Tickets | Owner | State (measured; the date is in each cell) | Next |
|---|---|---|---|---|---|---|
| 1 | **Stabilize** (highest priority): the root causes of "flying rocks, no opening doors, double walls, flicker" removed at their source | FIX.791-800 closed, each with its check at 0 and pictures passed; the 152 map edits tied to them verified (closed or reopened); the user's acceptance page empty; open P0/P1 fixes at 0 or each with a recorded decision; the verifier map tier green | FIX.791-801, FIX.746, FIX.761; the P1 list less the ones "covered by" a root-cause ticket | coordinator; sessions per the table below | measured 2026-12-14 (records on main): 6 of 13 named tickets final; 5 open and 2 at gate. The new baseline landed as f7581593a2. | Verify the affected root-cause classes and tied room edits; coordinator. |
| 2 | **Finish the unfinished topics** (one at a time, beside goal 1 where they share its tickets) | each topic below passes the user's look and its tickets are closed | the list below | per topic | measured 2026-12-14 (records on main): 7 groups, 36 distinct named tickets; 16 final and 20 still active. The group rows retain their scope and membership. | Verify the landed root-cause work and tied edits after the baseline; coordinator. Each group closes only on its recorded acceptance. |
| 3 | **Release track: prepare the release** (client side, beside goal 1 where it touches no world code; the user, 2026-12-04: "This is release train track. Performance, UI, Releases, testing online stuff, built in clients - all release tracks"). Includes blocked frame time under ~15 ms (PERF.50 and its slices; the user: "Frame time may be high, but blocked frame time must be below 15ms or so", "we shall place this topic higher on priority list") | a private test release installs and updates on Linux and on Windows (Wine first) | FIX.760, FEAT.238, PERF.50 (PERF.14, 3, 11, 18, 2, 20, 42, 45, 65), PERF.64, FIX.821, FEAT.442, FEAT.411, FEAT.456 (line engine), FEAT.575-579 (config tree, setup and editors, templates, slots, manual), FEAT.545, FEAT.588, FIX.1017, FIX.1012-1015, FEAT.585; closed 2026-12-09: FEAT.418, 424, 425, 426, 450; FEAT.457 superseded (ADR 0302) | Release train | measured 2026-12-14 (records on main): 13 of 36 named tickets final (one superseded); 12 open, 4 at gate and 7 at shots. v0.2.2 is published; no new publication authorized. | Reconcile remaining release tickets with landed work and verification evidence; release track through coordinator. |
| 4 | **Fast loop: bake in minutes, tests in a minute** (the user, 2026-12-05: "Would bake run 3 mins instead of 43, would tests run 1 min instead 5. There would be no waiting time"; agreed the same night with "one number per item"); 2026-12-09: "Every step is SINGLE, every step is RESUMABLE", "This is a MUST", "Partial results have to be extended, not thrown out") | a small map edit bakes in minutes (only changed rooms and their neighbours); a release bake starts no Godot; steps hand over only through the piece store; the pack holds the game's binaries only; every step runs and resumes alone by name; a replay with unchanged inputs takes seconds; a failed landing resumes at the failed step; a scene test Godot starts in ~10 s; a gate takes a few minutes; every landing on this goal names the number it moved | FEAT.586 (P0), PERF.79, PERF.80, PERF.76, PERF.77, PERF.78, PERF.2, PERF.58, PERF.59; start-up: PERF.51; FIX.914 | bake: Bake reshaping; landing resume (PERF.80): Tools; map tests (PERF.58, PERF.59): coordinator worker | measured 2026-12-14 (records on main): 1 of 11 named tickets final; 6 open, 1 at gate and 3 at shots. The baseline landed as f7581593a2; reconcile its measured timing evidence before closing speed tickets. | Measure the resumed bake before updating speed claims; bake owner and coordinator. |
| 5 | **Performance track** (the user, 2026-12-12) | the room build paced to the machine, props one item per piece, no long frames | PERF.99, PERF.100, PERF.102, PERF.103, PERF.104, PERF.105, PERF.106, PERF.107, PERF.111 (visible prop priority), PERF.112 (fair frame budgeting), PERF.113 (native tile decoding) | mume-2f (room build); the laptop implements | measured 2026-12-15: PERF.111 and PERF.113 are in coordinator integration, each with a passing branch gate. PERF.112 remains a scheduling proposal. The bake producer pair and room queue have separate integration evidence. | Confirm matching prop plans, side records, queue, world and native library before the requested laptop Bree arrival test; coordinator and Performance track. |
| 6 | **UX & UI track** (the user, 2026-12-12) | Neon's six tracks landed and seen by the user | FEAT.434, FEAT.456, FEAT.579, FEAT.592, FEAT.593, FEAT.595, FEAT.596, FEAT.597 | Neon (lead); the laptop; Codex | measured 2026-12-14 (records on main): 0 of 8 named tickets final; 7 at shots and FEAT.597 at gate. UI landings are recorded, but these ticket records have not reached final status. | Reconcile FEAT.597 copy/reset with the landed UI, then verify and accept the landed UI tickets; coordinator, using recorded UX handovers. |
| 7 | **Bake reshaping track** (the user, 2026-12-12) | Python steps read and write pieces in the store, resume independently and recompute only what an edit reaches. Only final exporters write files. The game reads binary only (ADR 0328). | FEAT.586, FEAT.598, FEAT.599, FEAT.600, FEAT.601, FEAT.602, FEAT.603, PERF.110, FEAT.604, FEAT.605, FEAT.606, FEAT.607, FEAT.517, PERF.79, PERF.80, FIX.1109, FIX.1138, FEAT.615, FEAT.616, FIX.1139, FIX.1140, FEAT.617, FIX.1141, FIX.1142, FEAT.618 | Bake split session | measured 2026-12-14 (records on main): 0 of 25 named tickets final; 24 open and FIX.1109 fixing. worldbase1214 landed as f7581593a2. Found audit branches and the burial-mound map edit remain held. | Reconcile the landed baseline tickets and verification evidence before clearing held work; bake owner and coordinator. |
| 8 | **Improving visuals track** (the user, 2026-12-13) | AgX + bloom + SSAO/SSR + sky ambient + aerial haze live on Forward+, warm town lamps and glowing windows at dusk/night, PBR roughness/specular in `palette.gdshader`, grounded Bree facades/props, organic ground macro-variation, and oblique town framing | FEAT.609, FEAT.610, FEAT.611, FEAT.612, FEAT.613, FEAT.614 | Visuals session | measured 2026-12-14 (records on main): 0 of 6 named tickets final; all 6 at shots. Visual changes have landed with the bake deferred; acceptance is still outstanding. | Verify the affected whole rooms on the completed baseline and record acceptance; coordinator. |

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

| Topic | What is still open | Tickets | Who |
|---|---|---|---|
| Old GPUs | the release starts on the lowest bar (Intel MacBook Pro, Radeon Pro 5300M, ADR 0292) and a first start picks safe settings by itself. Landed: start log, Minimum by adapter, safe start, bounded land bake, launcher Graphics panel, warm-up only what a start needs; decisions ADR 0298. In their gates 2026-12-09: the first start's pick from a hardware table (FEAT.573), the start ladder with the land bake's two-trip rule (FEAT.565, FIX.1002), no GPU readbacks on the room build (FIX.1001). Open: proof on the tester's Mac with the next release (the list is in FIX.996; FEAT.556 closes with it), the start record and crash reporting (FEAT.567), start smokes on software drivers (FEAT.568), the minimum-spec text (FEAT.569), symbols per release build (FEAT.570), the plain land (FEAT.566); the land within 16 texture inputs on every renderer (ADR 0293, PERF.62): the small land shader is at 22 on Vulkan, 19 once slices 2 and 3 land, 16 with the far levels from the bake and the regions' rock; plan `docs/plan/hardening-old-gpus-draft.md` | FIX.996, FEAT.556, FIX.1001, FIX.1002, FEAT.565, FEAT.566, FEAT.567, FEAT.568, FEAT.569, FEAT.570, FEAT.573, PERF.62, FEAT.472, FEAT.473, FEAT.504 | mume-d6; FEAT.566 and PERF.62: Land shader; FEAT.570: Release train |
| Old kits (one cleanup ticket) | retire Kenney and Quaternius: 14 groups still drawn, 190 MB of dead files | FEAT.399 | paused |

### Later

| Topic | What is still open | Tickets | Who |
|---|---|---|---|
| Players' finds | apply the gathered examines, looks and exits | FEAT.406 | later |

## Bake and tooling track

The user, 2026-12-10: "Take all bake tickets and place them in an extra track. Do not mix them with the rest of FIX'es, PERF or
feature tickets." Its tickets (the bake and its speed, landing, gates and tests, the store and machines, process, docs
and the registry: nothing a player notices directly) are listed in [the bake track](bake-track.md), apart from the groups
above. Goal 4 (fast loop) draws its work from it. A bug a player can see stays with its group even when its fix is in the bake.

## Tools and UX topics

The [December 10 handoffs](../history/track-handoffs-2026-12-10.md) preserve original requests and measurements.
Follow each ticket for current work and the board for pending answers.

| Topic | Tickets |
|---|---|
| Session workflow | FIX.1155 |
| Test fixtures | FIX.1089 |
| Status board | FEAT.583, FEAT.608 |
| Landing and slot tools | PERF.80, PERF.82, FIX.1037, FIX.1038, FEAT.591 |
| Readings (gr-1) | FEAT.582 |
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
