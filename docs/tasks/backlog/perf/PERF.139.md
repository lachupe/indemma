---
id: "PERF.139"
kind: "perf"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "A fingerpost is 2-4 nodes instead of 80-95; the forest tour holds about 300 prop nodes instead of 4,583 and props.nodes drops from 0.9-1.1 s a leg", "scenario": "Same forest and Bree rooms drawn from prefabs look the same as before"}
fast_check: "Contract check: one prefab and one mesh instance per prop kind; no new mesh per instance for glows, lamps and windows (ratchet 0)"
deep_check: "The study probe cold and warm; census by node name before and after; pictures of Bree and forest props"
topic_plan: "docs/plan/loading-track.md"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
closed: "2026-12-18"
---

# PERF.139 — Procedural props as prefabs: one merged mesh per kind, look, variety and material
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: Each procedural prop kind (signs, fingerposts, trade signs, benches, wells, barrels, campfires, ladders, bridges and decks; about 60 kinds) is made once per (kind, appearance, variety, material) as one merged mesh and placed as one MeshInstance3D, from the Loading step (the bake later, once the variety is a fixed set). Also stop making a glow, lamp or window mesh per instance: fire glows, lamp glows and room windows (shutters, panes, frames) come from shared meshes (ShapeLibrary), not a new mesh per room.
Depends on: PERF.138 (the Loading step's worker job pattern); PERF.128 later for the bake path. Coordinate with PERF.36 (room tiles) whose props producer (slice 6b) reads the same facts.
Constraints: ADR 0404 (the Loading step, models and constructed-rooms caches); ADR 0328 (the game reads binary only); ADR 0242 (one start line, the warm-up gate stays); the frame budget's command and transcript priority stays. Forbidden: a hand list of models or kinds (the list comes from the release's asset list and the kind tables), a timing assertion in a test (timings are measured; tests guard counts and states), a raised slice or ratchet, a second cache beside KitLoad/ModelMeshes. The sign kit's random variety becomes a fixed set of varieties so a prefab can be held; item state that changes (lit/unlit) stays live and is not merged into the prefab.

Fact and owner: how a prop kind is drawn: `MapProps.place`/`dress`, `RoomObjectView.build`, `SignKit`, `ObjectBridges`, `ShapeLibrary` (294 boxes, 26 cylinders, 56 signboards held now), `FireView`, `MapRoomView.build_lamp`, `RoomWindows`. No facts.json row names it: add "prop prefab per kind" owned by one module in the same branch and delete the per-instance primitive path.

## Acceptance

- A fingerpost is 2-4 nodes (today 80-95, the PERF.36 note); the forest census at the end of the study's tour shows about 300 prop nodes (today 4,583: 2,998 sign pieces in 280 unique meshes and 1,585 other primitives in 86 unique meshes, for 366 shared meshes), and Bree and the halls drop in proportion.
- `props.nodes` own time drops from 0.9-1.1 s a leg and the Props family from 2.5 s (warm; 2.8 cold) a tour, worst frame from 68 ms; the target is stated in the first measurement of the branch, measured, not asserted.
- The prefabs are made in the Loading step and held: memory at most 0.1 GB (about 2,000 variants x 50 KB); the start line counts them.
- Fire glows (58 unique QuadMeshes for 114 nodes), lamp glows (57 SphereMeshes) and room windows (69 meshes, one each) share meshes from ShapeLibrary: the census shows about 5 unique shapes instead of 250 or more.
- A lit or unlit item, a door's state and anything the user changes keep working; the pictures of the same rooms stay the same.
- Failure case to show: the forest walk of the study (219 rooms) with the warm-up still compiling: no prop is drawn from primitives at run time, and no frame over 30 ms names `props.nodes`.

## Validation

- Fast: a contract check that each prop kind in the kind table yields one prefab entry and that placing a prop adds one mesh instance (node count per kind, not time); a check that forbids a new mesh per instance for glows, lamps and windows (ratchet to 0).
- Deep: the study's probe cold and warm; census by node name before and after; pictures of Bree and forest rooms with props.

## Decisions and evidence

- 2026-12-17 (the Performance session, FEAT.664): folded into FEAT.664 as slice 4 (props as prefabs and instance rows), the same work under ADR 0428 (rooms as baked chunks); continue there.

- Study inventory row 4 and 17, recommended order step 2; size 2-3 days. Option (a) bake it later or (b) prefab cache now.
- Priority P1: serves goal 5 and the user's "preload and fully draw" question for procedural models; props are the fourth main-thread family (2.5 s a tour).
- Related: PERF.138, PERF.128, PERF.36.

## Handoff / resume

Updated: 2026-12-18 evening: not yet brought onto FEAT.664's new tip (feat/room-chunks-1217, main and FEAT.655 merged); still perf/props-prefabs-1218 @ 652dc66416. Next: worktree off it, merge origin/feat/room-chunks-1217, gate, fresh review, hand over after FEAT.664.

Updated: 2026-12-18 (CET)
Commit: perf/props-prefabs-1218 (off feat/room-chunks-1217 @ 88163885ca; FEAT.664's slice 4 as its own branch)
Implemented: switch prepare_props (PerformanceSwitches, default off). PropPrefabs (src/runtime/bodies/prop_prefabs.gd, held in
MaterialLibrary, facts row props.prefab) folds a made-in-code prop's plain mesh pieces into one merged mesh per material,
vertex format and detail band; key = kind, appearance and the inputs the build read (RoomObjectView getters: variety, turn,
openings); a key with no live part is laid without building. Fingerpost variety is a fixed set of 8 and a deathtrap's skull
turn snaps to 0.1 rad, in both switch states. RoomFill plans every room's items at Loading and makes their prefabs and every
prop model mesh they name (548) once models are in; the tiles stage's note counts them. Fire glows, lamp glows and room
windows ask ShapeLibrary for one shared mesh a size (both switch states).
Validation: tests/prop_prefabs_smoke.gd. Proof <storage>/props-1218/notes.md and proof/: whole map 3,415 made-in-code prop
instances, 94 (kind, appearance), 106 prefabs, 27 MB; forest props 8,4xx -> 5,6xx nodes, unique meshes 607 -> 463, a
fingerpost 80 -> 9 nodes; props.nodes a leg Bree 903-1,680 -> 494-523 ms, forest 597-934 -> 490-670 ms, its worst frame
45-112 -> 24-48 ms; Loading time unchanged (the fill's 6-7 s of props slices run inside it), static RAM +250 MB; pictures
on vs off within the noise.
Bridges (the user 12-18 on the laptop: bridges came "very, very late", after running past): measured running 752 -> 184 at
two steps a second (Mobile, preset Laptop): the bridge shows 80-320 ms after its room's view, the switch cutting it to
82-190 ms and arrival-to-bridge 417 -> 224 ms in one pair; the room views themselves come at or after arrival when running
(the window behind, step worst 3-12 s), while the far land already shows the river: the lateness is the room window's
order and budget (FEAT.664's rooms ready in Loading), the props part only its tail. PropLooks.bridge_look() is now the one
decision of a bridge's look; PropsAhead prepares each bridge room's own look and deck model in Loading.
Next action: decide the switch's default with the user; explain props.slot rising 150-230 ms in the forest with the switch on
(unexplained, machine loaded); the 30 ms frame target is not met in every run; ticket-1's "about 300 prop nodes" is out of
reach while kit-model props are one node each (most of the remaining 5,600).
Blockers / unverified: the warm-up-compiling forest walk (failure case) was not run on the laptop.
