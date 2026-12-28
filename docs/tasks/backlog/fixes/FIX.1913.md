---
id: "FIX.1913"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 784 the crystal in the rock reads as crystal, not as a checkerboard over walls and floor"}
topic_plan: "self"
fast_check: "a rule on the facet cells"
deep_check: "pictures at 784 and one crystal tunnel"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop", "Parallel ticket bugfix orchestration", "f84ba557-bd72-40c9-9e92-6ef8eaad1623"]
landed: "5047f9aab6da 2026-12-27"
landed_work: "62762bb37fb6"
review: {"reviewer": "Opus reviewer a9131a75e868ff79a (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "6f09bbd756e1", "verdict": "land", "check": ["crystal_facet_smoke"], "source": "storage/bugfix-1226/1909-1913-review.md", "topic": {}, "recorded_by": "f84ba557-bd72-40c9-9e92-6ef8eaad1623", "landed": "5047f9aab6da 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1913 — A crystal cave's rock is covered in grey and black squares
## Goal and scope

Request: the lead session, 26 Dec 2026, from the picture run of FIX.1802: the cave at 784 has grey and black squares over its rock, walls and floor.
Outcome: a cave whose words name crystal shows glints or crystal faces in its rock, not a checkerboard. Find the cause in the crystal layer of `cave_shell_top.gdshader`; no change to which rooms have crystal unless the user asks.
Depends on: none
Constraints: the crystal overlay comes from the room's words (FEAT.453, `tone.overlays_of_text()`); the rooms keep their crystal.

## Acceptance

- At 784 (Glittering Caves) walls and floor read as rock with crystal in it: no square cells a player can pick out.
- The same holds in another crystal cave (37221 Azure Cave or 17277 Crystalline Cavern).

## Validation

Pictures at 784 and one other crystal cave. Before: `<storage>/bugfix-1226/1802-pics/before-c784-b80818b535.png` (branch fix/1802-seam-panel-1226 @ b80818b535) and `<storage>/bugfix-1226/1802-pics/c784.png` (@ 2cc4931a92). They show the same squares.

## Decisions and evidence

- Real in the game, not the rented machine's import: the squares are computed in the shader from no file. `crystal_facet()` takes one random normal for each cube of 1/CRYSTAL_SCALE m (31 cm); where `crystal > 0` the fragment mixes 70 % to that normal, 80 % to the grey-blue CRYSTAL, roughness 0.1 and specular 0.65, so each cube reads as a flat grey or black square. The run logs (run.log of both runs, import.log of the second) name no texture that failed to load, and two separate runs drew the same squares.
- Material at 784: the streamed cave shell, `cave_shell_top.gdshader`. Stone: no rock, ground or hewn words, so the land's rock (surface layer 0). Second layer: `surface_dirt_crystal.y` (crystal, 1.0 from "crystals ... are scattered" and the name), with the mineral overlay.
- The same layer is on in every room whose words join crystal to the hollow: 84 rooms of the map by `tone.overlays_of_text()`, 38 of them CAVERN or TUNNEL (784, 17277, 21371, 37221, 37560, 108247, 112299 among them). Only 784 has been looked at.

## Handoff / resume

Updated: 2026-12-26
Commit: none, nothing built
Next action: pictures of one more crystal cave, then fix the facet cells at their cause.
Blockers / unverified: how often a player sees it outside 784.

## Independent review 2026-12-26 · 6f09bbd756e1 · Opus reviewer a9131a75e868ff79a (independent, read only)

- reviewer: Opus reviewer a9131a75e868ff79a (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 6f09bbd756e1
- verdict: land
- check: crystal_facet_smoke
- source: storage/bugfix-1226/1909-1913-review.md
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## Cure 2026-12-26

claude/fix-1909-1913-cave-exits-0e0db1 @ 6f09bbd756. crystal_facet() gave each lattice cube one random normal on the whole sphere: square cells, half of them facing into the rock. Irregular cells now lean from the surface normal. It runs only where the rock has crystal. Cost per crystal pixel: 27 hashes, frame time not measured. Check: crystal_facet_smoke@forward_plus (capture tier, run by name). Pictures: <storage>/bugfix-1226/1909-pics4/. Seen beside it, not filed: black slivers in the floor at 37221, stretched rock texture at 784.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
