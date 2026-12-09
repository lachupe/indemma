---
status: current
checked: 2026-12-03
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

| # | Goal | Done looks like | Tickets | Owner | State (measured 2026-12-02) | Next |
|---|---|---|---|---|---|---|
| 1 | **Stabilize** (highest priority): the root causes of "flying rocks, no opening doors, double walls, flicker" removed at their source | FIX.791-800 closed, each with its check at 0 and pictures passed; the 152 map edits tied to them verified (closed or reopened); the user's acceptance page empty; open P0/P1 fixes at 0 or each with a recorded decision; the verifier map tier green | FIX.791-801, FIX.746, FIX.761; the P1 list less the ones "covered by" a root-cause ticket | coordinator; sessions per the table below | landed: FIX.792 (53,174 hanging pieces to 0), FIX.793 S1+S2a, FIX.796 steps 1-2, FIX.791 tool steps, FIX.800 steps 1-4, 6, 7a; 331 open fixes (P0 3, P1 94) | doors (FIX.794) is the critical path; landed fixes to pictures every night |
| 2 | **Finish the unfinished topics** (one at a time, beside goal 1 where they share its tickets) | each topic below passes the user's look and its tickets are closed | the list below | per topic | see the list | see the list |
| 3 | **Release track: prepare the release** (client side, beside goal 1 where it touches no world code; the user, 2026-12-04: "This is release train track. Performance, UI, Releases, testing online stuff, built in clients - all release tracks"). Includes blocked frame time under ~15 ms (PERF.50 and its slices; the user: "Frame time may be high, but blocked frame time must be below 15ms or so", "we shall place this topic higher on priority list") | a private test release installs and updates on Linux and on Windows (Wine first) | FEAT.418, 424, 425, 426, 450, FIX.760, PERF.50 (PERF.14, 3, 11, 18, 2, 20, 45), FIX.821, FEAT.442, FEAT.411, FEAT.456/457 (line engine, client language), FEAT.238 | Release train | launcher safety and the UI review landed (on the user's try page); font handed over | the line engine's first step; FIX.760 in Wine |
| 4 | **Fast loop: bake in minutes, tests in a minute** (the user, 2026-12-05: "Would bake run 3 mins instead of 43, would tests run 1 min instead 5. There would be no waiting time"; agreed the same night with "one number per item") | a small map edit bakes in minutes (only changed rooms and their neighbours); a scene test Godot starts in ~10 s; a gate takes a few minutes; every landing on this goal names the number it moved | bake: FIX.914, the bake roadmap (settle leftover, edges cache, narrow keys, one stage), the per-room model (storage/coordinator/FABLE-per-room-bake.md); start-up: PERF.51 (overlay merged once), a light load for one-room tests, shared map-test Godots, shared imports, real memory per test Godot | bake: Bake reshaping; start-up and tests: coordinator worker (PERF.51), then an owner after the 2026-12-05 wide bake | bake ~43 min whole-map every time; overlay read 6.7 s of a 28 s world load; scene test median 48 s; gate median 7 min, mean 12 min (2026-12-04) | PERF.51 step 1 (measure the overlay split), the edges proof |

## The unfinished topics (goal 2)

Each joins the root-cause ticket that removes its cause; a topic closes when its ticket and its own map edits do.

| Topic | What is still open | Tickets | Who |
|---|---|---|---|
| Caves | ways up and down steps 3-7 (beside pairs under rock, supports, openings on land, arrival, the census as the gate); flicker and torn lids; light | FIX.795, FIX.796 steps 3-4 | Caves |
| Walls and miniatures | one owner per stretch of side (S3), the closed-side check for mouths and frames; miniatures' walls and ground | FIX.793 S3, FIX.799, blocks B6/B7 folded into FIX.793 | Cities |
| Doors | the cover of a secret way goes away as soon as it is discovered (the user, 2026-12-02); a door drawn where the map has one, its leaf swung by its state; one key for "discovered" and "open" | FIX.794 (bake side: Cities; the game's one leaf drawer: Caves) | Cities, Caves |
| Houses | **The look up close (the user, 2026-12-03: "I think it is very important to improve the looks when zoomed in")**: the near rule (a house fills its plot, height by storeys, door by folk) and the models measured, before the in-place buildings; one model chooser (house_waves folded in); far away the buildings follow the trees (landed) | FEAT.271, FIX.797 (step 3, size slices 2-4), ADR 0215 | Blue Mountains |
| Models | a building's model chosen by its words and the hand, not a hash; hand models drawn; FEAT.393's design | FIX.797 (visible part first: steps 4+3, then 5+7) | Blue Mountains |
| Terrain and land | heights against the words (summits, flat hills, Bree hill), hand heights held, cliffs drawn | FIX.798 steps 4+5, then 2+3 | UI Fixes |
| Storey height by culture | hobbits small, trolls huge (the user, 2026-12-02), replacing the fixed storey that holds trolls to 4.3 m | FEAT.455 | after goal 1's walls |
| Cities as icons | Bree hill (a FIX.798 case); Rivendell's valley | FEAT.200, MAPEDIT.903, FIX.308 | paused until FIX.798 |
| Old kits | retire Kenney and Quaternius: 14 groups still drawn, 190 MB of dead files | FEAT.399 | paused |
| Land textures | gravel, paths and other ground the words name, mixed with the land (the user asked 2026-12-03: "Land textures? (gravel, any others?)") | FEAT.269, MAPEDIT.1197; roadmap "Later: land cover" | to plan |
| Cave slopes as ways | caves whose way down or up to a neighbour is a slope, not a hole (the user, 2026-12-03: "Caves supporting downward and upward slopes as down exits to the neighbour rooms?") | FIX.795 steps 3-7 | Caves, after the ways look |
| Cave variety and roughness | more decor and shape variation, rougher walls ("currently they are very smooth", the user, 2026-12-03); hewn drawn as hewn | FEAT.453, FIX.816 | Caves, UI Fixes |
| Sound | the whole sound and music topic in the user's order (2026-12-06: "Start with simple refinement, then fable review, then introduction of the basic sound system ... Do this as directional sound. Sounds have sources, esp in fps"): FEAT.454 concept, a Fable review, then the engine with Settings > Sound and the strip over the minimap, zone music, beds by room/subzone/biome, room-word sounds, fight and world sounds from their sources | FEAT.454 (concept), FEAT.528 (engine, tab, strip), FEAT.529 (zone music), FEAT.530 (beds), FEAT.531 (room-word sounds), FEAT.532 (fight and world sounds), FEAT.535 (#sound rules and sound commands) | Cities |
| World scale | a landscape scale outdoors, scale classes underground (the user asked 2026-12-03: "World scale in general?") | FEAT.104 | to plan |
| Exits and secrets | every exit and secret drawn where the map has it, covers that go when discovered, no closed side over a through-way (the user asked 2026-12-03: "Exits and secrets in general?") | FIX.794, FEAT.155, FIX.663 | Cities, Caves |
| Players' finds | apply the gathered examines, looks and exits | FEAT.406 | later |
| Old GPUs | the release starts on the lowest bar (Intel MacBook Pro, Radeon Pro 5300M, ADR 0292): the crash pieces landed (start log, Minimum by adapter, safe start, bounded land bake, no GPU readbacks, launcher Graphics panel, warm-up only what a start needs); open: proof on the tester's Mac with the release of 2026-12-09 evening (the list is in FIX.996), the readbacks left (FIX.1001), the start ladder (FEAT.565), a plain land for Minimum and Compatibility (FEAT.566), the start record and crash reporting (FEAT.567), start smokes (FEAT.568), the minimum-spec text (FEAT.569), symbols per release build (FEAT.570), the first start's preset from a launcher table (FEAT.573), input and output delay under one frame (PERF.64); decisions ADR 0298; plan `docs/plan/hardening-old-gpus-draft.md` | FIX.996, FEAT.556, FIX.1001, FIX.1002, FEAT.565, FEAT.566, FEAT.567, FEAT.568, FEAT.569, FEAT.570, FEAT.573, PERF.64, FEAT.472, FEAT.473, FEAT.504 | to plan |

## Important fixes

Generated, never kept by hand: `python3 tools/task_index.py list --kind=fix --priority=P0` and the fixes a goal row names.

## Not goals now

New topics, side quests and ideas become tickets (P3 unless the user says otherwise) and wait; see the roadmap's "Later".
Deferred on 2026-12-02 (Fable's plan, section 5): water, growth, the model-file migration, the old kits, cave mouths' span copy,
Rivendell, PERF other than PERF.50 and its slices (moved into goal 3 on 2026-12-04), the 388 map edits tied to no root cause, and all P2.
