---
id: "FEAT.743"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"scenario": "The dwarven and elven_house walls of 1496, 13353, 37247, 96472 and 3 show scanned stone and plaster with relief, near and far, in the same views as before"}
topic_plan: "self"
fast_check: "tests/material_library_smoke.gd"
deep_check: "tests/shader_compile_smoke.gd"
stage: "in-progress"
branch: "feat/wall-surfaces-743-1223"
worktree: "mume3d-walls-743"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-walls-743", "branch": "feat/wall-surfaces-743-1223", "started": "2026-12-23T19:52:19Z"}
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
review: {"reviewer": "independent Opus review, fresh context", "day": "2026-12-24", "sha": "17eb09cd67", "verdict": "land", "check": ["test_shader_materials.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-743.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
---

# FEAT.743 — Walls inside rooms wear scanned stone, plaster and wood with real relief, as the new houses do
## Goal and scope

Request: the user, 2026-12-23, on dwarven and elven rooms: "Why are the textures and walls so plain - will this be improved?"
Outcome: the wall kits' stone and plaster wear scanned materials with relief; shapes, carving, joints and colour stay. First a trial on dwarven and elven_house.
Constraints: ADR 0490 (which kit a wall wears stays the bake's), the camera fade, the storey cut and the instanced drawing go on as they are.

Fact and owner: new: wall.surface, src/runtime/ground/wall_surfaces.gd:lay

## Acceptance

- In 1496 west, 13353 north, 37247 west, 96472 north and 3 south the walls show stone and plaster with relief, near and far, where they were flat before.
- A long wall does not repeat piece by piece, and no stone's grain runs across a joint.
- Fade, storey cut and see-through work as before, with no more draw calls.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request and first findings 2026-12-23

The user: "Why are the textures and walls so plain - will this be improved?" Measured: the dwarven and elven_house wall pieces (assets/wallkits, 4 x 4.2 units) and Ruined_Stone_Cottage have one 1024 x 1024 colour picture for the whole piece, front, back and top together, and no normal and no roughness picture. The plain elven bay's plaster lies at about 41 texels a unit (FIX.1575). The game adds a relief from the colour alone (Palette.with_relief). The houses built in FEAT.633 wear scanned materials with height, normals and roughness (data/house_kit/materials.json, house_relief.gdshader). Outcome: the wall kits' surfaces take those scanned materials (more layers where a culture needs its own stone), the models keep their shape, carving and colour; long walls do not repeat piece by piece; no worse frame time on the laptop. Order: a trial on the dwarven and the elven house kit, same views before and after in the game, the user looks; then the other kits (numenorean, mannish, ruined, orcish, troll, timber), gates and columns, then old one-picture ruins and houses.

## Independent review 2026-12-24 · 17eb09cd67 · independent Opus review, fresh context

- reviewer: independent Opus review, fresh context
- day: 2026-12-24
- sha: 17eb09cd67
- verdict: land
- check: test_shader_materials.py
- source: storage/topics/feat-633/review-43/claude-1221/review-743.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Review and state 2026-12-24

Review of 4b8cd71bc0 held it for three fixes (scanned walls stayed storey-cut; no test for it; two shader material files missing). All three are in 17eb09cd67, checked by House kit in the diff: new test red before, green after, 8 of 8 on the rented machine. No second review. Lands after tonight's bake: merge main, landing gate. Unmeasured: GPU frame time.
