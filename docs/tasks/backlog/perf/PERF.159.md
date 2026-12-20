---
id: "PERF.159"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.159 — Shader warm-up at start floods the log with ~125k render errors (mip 5 out of bounds, null framebuffer)
## Goal and scope

Request: found while reading the user's laptop run of 2026-12-20 11:25 (the user: "check if C++ libs report something
or if the game crash was obvious").
Outcome: the start-up shader warm-up draws without engine errors.
Evidence: godot.log of that run holds about 125,000 engine errors, all from 11:25:34 to 11:30:35 (the warm-up, before
login): 27836 `Condition "!draw_list.active"`, 13918 each of `Parameter "framebuffer" is null`, `Index p_mipmap = 5 is out
of bounds (named_texture.format.mipmaps = 5)` and `Condition "rid.is_null()"`, 6959 each of a pipeline/uniform-set/
attachment group (`Mismatch fragment shader output mask (1) and framebuffer color output mask (0)`, `All attachments
unused`). They point at a downsampled pass (glow or a mip chain) drawn at a mip level the small hidden warm-up view does
not have. Printing them also costs time: the warm-up took 302.9 s for 320 pipelines that run.
Not the cause of the 12:09 stop (PERF.157) and no C++ library (mumecore, band_body) logged anything.

## Acceptance

- A warm-up run (laptop or test machine, Mobile) logs no engine ERROR line.
- The warm-up's time a pipeline is reported before and after.

## Validation

perf_tour or the warm-up probe on the test machine: count of ERROR lines in godot.log, warm-up set_ms.
