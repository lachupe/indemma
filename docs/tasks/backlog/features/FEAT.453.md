---
id: "FEAT.453"
kind: "feature"
status: "open"
priority: "P1"
area: "caves"
renamed_from: []
owner: "unassigned"
---

# FEAT.453 — Cave and tunnel surfaces from the game's words: mixed surfaces in one hollow, earth and burrows, granite, marble, basalt and the rest
## Goal and scope

The user, 2026-12-01, on extending the rock relief (parallax POC ffe54425b, rock colour per room 718fa6a04) to more surfaces and the
tunnels' shapes: "Can we extend rock relief to support other types or kinds of surface material? Including also the way the shape of
the tunnels behaves? Hewn, dirt earth tunnel etc?"; then "I'd like to add as many as we have mentioned in the game for tunnels"; then,
on the proposal below: "File and start work on this topic. This brings the biggest visual improvement right now". Track: Caves.

Census and proposal (every TUNNEL and CAVERN room, 3,933; keyword counts are upper bounds, a reading pass per room confirms before a
rule): indemma-knowledge proposals/tunnel-surfaces-2026-12-01/ (PROPOSAL.md, census.py, census.json). Today one hollow is one mesh
with one stone (bake/cave_shell/tone.py stone_of(): "", ice, hewn; RockMass.STONE_MAPS), its tone per point (soot, damp, rust, pale)
and three finishes (natural, rough, finished; bake/cave_shell/rooms.py).

Order (the proposal's, the user's go):
1. The engine change: mixed surfaces in one hollow: a per-point surface weight (as the tone already is) in cave_shell.bin, a
   texture array in the rock shader, the relief (parallax) reading each surface's own height map.
2. Packed earth / soil / dirt (about 389 rooms) and clay and mud (151, a wet earth variant), with the burrow shape (round, lumpy,
   sagging roof, slumped foot).
3. Granite (99), marble (60), basalt (42; columnar shape).
4. The rest: limestone / chalk / sandstone (one layered set, tinted), slate / shale, obsidian, crystal / quartz (an overlay).
5. Overlays by the words: wet sheen, roots, webs, fungus, moss, ore veins, slime; new shapes water-worn and collapsed.

Textures: CC0 sets like Ice001 and Rock050 (ambientCG); no Meshy spend. Sand and gravel are floors; masonry and brick are the kits.

## Acceptance

- One hollow draws two or more surfaces, each with its own grain, colour and relief, blended where the words change between rooms.
- Tunnels take different forms by their words (burrow, water-worn, collapsed, columnar, hewn), and carry plenty of dressing
  from their words (roots, webs, fungus, moss, ore, slime, formations, rubble).
- Earth tunnels (the Troll Warrens, the Road to Tharbad's burrows) read as earth with a burrow's shape, not grey rock.
- Every surface comes from a room's words (a rule over the reading, no hand list), and a room with no material words keeps today's rock.

## Validation

Bake tests for the surface weights (tests of bake/cave_shell); a rock shader smoke; tools/quick_gate.sh; off-screen pictures of a
mixed hollow (the Troll Warrens 6858/6860, an ABR ice-and-rock run, a Moria hewn hall) after the package's bake.

## Decisions and evidence

- 2026-12-01 the user: file it and start (quoted above). Recorded by the Cities Icons session, handed to Caves.
- 2026-12-01 the user, after the go: "Make sure to have different forms of the tunnels and a lot of \"decoration\"". So the shapes
  (burrow, water-worn, collapsed, columnar, beside natural, rough, finished) and the overlays and things in the hollow (roots, webs,
  fungus, moss, ore veins, slime, formations, rubble, the props the words name) are part of the goal, not an afterthought: each
  step brings its tunnel form and its dressing with its surface.
## Handoff / resume

Updated: 2026-12-01 CET
Commit: none yet
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: Caves: step 1, the per-point surface weight and the shader's texture array
Blockers / unverified: none
