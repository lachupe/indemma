---
id: "FIX.821"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.821 — The game takes 13.9 GB at the character select (no rooms cached), swapping a 30 GB machine
## Goal and scope

Seen 2026-12-03 00:40-00:55 on the test machine: the user's game (main 932113188, built-in core, character select,
shaders compiling 59 %) held 7.4 GB in RAM and 6.4 GB in swap, 13.9 GB in all, beside a landing package and tests; the
machine swapped (IO pressure 68 %) and the game stalled, then crashed (FIX.818). Its log says the room cache's budget
was 4.4-7.1 GB, "it shrank, 0 frames evicted": at the character select the cache held nothing, so the 13.9 GB is the
game's base footprint (the map, the shader compile, the world kept built behind the logo screen), far over the 3.5-5.6
GB a full-map Godot took before. The coordinator: "That's a real problem for players". Measure where it goes (Godot's
own memory monitors: static, objects, resources, video; a heap profile), at the start window and at the character
select, then cut it.

## Acceptance

- The game's base footprint at the character select stays under 6 GB on the test machine's map; a check warns on rise.

## Validation

A smoke for the rule, and the user's look online.

## Decisions and evidence

- Crash log and the session's lines: <storage>/crash-1203/godot-0053.log (main 932113188, 2026-12-03 00:53).

- 2026-12-03, the coordinator from Fable's crash analysis: measure first, then try MALLOC_ARENA_MAX=2 or malloc_trim, a
  smaller shader warm-up, and no world built behind the character select.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: measure at start and at the character select (a headless run with the monitors logged); list the big holders
Blockers / unverified: none
