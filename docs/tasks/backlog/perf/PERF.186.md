---
id: "PERF.186"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "ns per pixel before and after on the weak stand-in and the RTX (the audit's glbench) for props, a rock mass and a cave wall; before/after pictures of a prop close and at play distance, one cave and one cliff near, for the user's look"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke on the three renderers; count_ref.py --compare"
deep_check: "glbench and the before/after pictures"
worker_size: "medium"
implementers: ["a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "mume-14"]
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.186 — Props and rocks pay for noise they do not need: gloss noise at any distance, and the old rock noise laid over the scanned rock
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader": "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." Found by the session "Shader code audit" (<storage>/topics/shader-audit-1222/findings.md, items 3 and 4; P1 of docs/plan/shader-review-1221.md); plan step 7.
Outcome: (a) the props' gloss noise (palette.gdshaderinc:423: two 3D noises per pixel at any distance, moving roughness by at most
+-0.06 on plain props, +-0.10 on others) fades out by pixel size as surface_detail() does and is skipped at 0; a constant on the
Minimum and Laptop presets. (b) rock_mass.gd rock_material() no longer gives every rock DETAIL_ROCK when the scanned rock pictures are
there, so surface_detail()'s seven 3D noises (palette.gdshaderinc:268-284) stop lying over the scanned rock (cave_shell_draw.gd
shell_rock() inherits it).
Evidence (audit, weak = arch's small AMD chip, ns per pixel): props 1.54 -> 0.60 without the gloss noise, 0.68 with a fade by pixel
size (palette, palette_both, palette_cut, tuft, frame_soil have it). Rock mass 3.77 -> 0.71, cave wall 6.29 -> 1.94 weak; RTX rock
mass 0.15 -> 0.06, cave 0.89 -> 0.88 (the parallax is the RTX cost). A part of the cave change (6.3 -> 5.0) is proven the same picture.
Constraints: (a) hardly visible, (b) the rock gets a shade calmer and lighter near the camera: both need the user's look before landing.

Fact and owner: palette.gdshaderinc and the rock owners (`tools/facts.py who palette`, rock_mass.gd, cave_shell_draw.gd).

## Acceptance

- Weak-chip and RTX ns per pixel before and after for props, a rock mass and a cave wall.
- Before/after pictures: a prop close and at play distance; one cave and one cliff near; the user's look.

## Validation

Fast: shader_compile_smoke; warm_pick_smoke if a material changes. Deep: the pictures above in the track's picture batch.

## Decisions and evidence

- 2026-12-22: filed from the audit by the Shaders track.

## Handoff / resume

Updated: 2026-12-22
Next action: a worker of the Shaders track.
Blockers / unverified: none

## Note 2026-12-23

2026-12-23: in land/shaders-nobake-1223 @ 24950b19b045ca0068cf96bba6973af3fcba9dbd (PLEASE LAND sent, gate 9 of 9). Ticket stays open: PERF.18 needs its GPU batch (18b-run.md); PERF.186 needs ns per pixel and the user's look. The user: 'Land everything you have', so the change lands before the pictures.

## Note 2026-12-23

Landed on main 4b3e586670, 2026-12-23. Ticket stays open: PERF.18 for its GPU batch and guard; PERF.186 for ns per pixel and the user's look.

## Closing reason 2026-12-31

In the game since 4b3e586670: cave rock 6.29 to 1.94 ns a pixel on a weak chip. The user's separate look at it was not recorded.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
