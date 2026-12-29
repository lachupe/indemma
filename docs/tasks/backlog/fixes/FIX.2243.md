---
id: "FIX.2243"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "a long walk through Bree and a shell cave prints no instance_buffer_pos and no too-many-instances line on either renderer"}
topic_plan: "self"
fast_check: "a count of slot holders, red before the cure"
deep_check: "landing gate and before/after pictures"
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
