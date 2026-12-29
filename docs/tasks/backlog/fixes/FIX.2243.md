---
id: "FIX.2243"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Hardening"
verification: {"scenario": "a long walk through Bree and a shell cave prints no instance_buffer_pos and no too-many-instances line on either renderer"}
topic_plan: "self"
fast_check: "a count of slot holders, red before the cure"
deep_check: "landing gate and before/after pictures"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "cd0b87150704", "verdict": "land", "check": ["rock_held_cut_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-152.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-1784"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:49:02Z"}
---

# FIX.2243 — The table for per-object shader values overflows: endless instance_buffer_pos errors in the console, and cuts, lamps and house shades go wrong
## Goal and scope

Request: the user, 2026-12-29: "Constant errors in console", with the engine line `Condition "global_shader_uniforms.instance_buffer_pos.has(p_instance)" is true` repeated without end.
Outcome: play, however far one walks, never fills the engine's table for per-object shader values (4096 objects), so neither this line nor "Too many instances using shader instance variables" appears, and no object loses its own cut height, house shade, lamp glow, dark pane or rock cut.
Known: an overflowing object gets no slot, and the endless line follows from that. Same fault as FIX.1282 (19 Dec), cured there for the common palette shaders only. Seen again in stored runs since 2026-12-27, main da3e28cd31 included (2960 lines).
Not known yet: which shader family fills the table. Suspects: house_relief / house_wall (every kit wall), the rock-held twins (every hung prop in a shell cave), lamp_glow, window_glow; and rooms kept in memory but not shown.
Constraints: a larger buffer alone is no cure. The OpenGL path names 4096 as the most the hardware supports. The looks these values give stay.

## Acceptance

- A census by shader of the objects holding a slot, before and after, at a dense town (Bree), a shell cave and after a long walk.
- The cure is a rule: which shaders may take a slot, and that hidden kept rooms do not fill the table. A test red before it guards the count.
- The same walk prints neither error line, on both renderers.

## Validation

- tests/shader_compile_smoke.gd, tests/storey_rendering_smoke.gd, tests/shell_open_smoke.gd and the new check of the count.
- Before and after pictures of one house, one lamp and one hung prop in a cave: no change of look.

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

## Independent review 2026-12-29 · 3804f2a6807f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 3804f2a6807f
- verdict: land
- check: shader_compile_smoke
- source: storage/topics/bugfixing-1224b/review-independent-149.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-29: stage A (e797cdd9d1) landed on main 146bda4fbd with nb14. Stage B on fix/2243-shader-slots-b-1229 in work.

## Independent review 2026-12-29 · cd0b87150704 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: cd0b87150704
- verdict: land
- check: rock_held_cut_smoke
- source: storage/topics/bugfixing-1224b/review-independent-152.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec: pictures of hidden cave ways, main 146bda4fbd against 1229m, unknown and found (secret-cave-sheet.png): 60185 west is bare rock until found and opens right; 60188 west is a door the room's words name. No difference between the two builds.

## Decisions and evidence

29 Dec, correction: 60185 west found is a shut brown slab with slits at its top corners, pixel-identical on main; not from this ticket, now FIX.2325.
