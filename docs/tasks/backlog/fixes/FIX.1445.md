---
id: "FIX.1445"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "No derivative is read after a discard and shader_compile_smoke is green"}
topic_plan: "self"
fast_check: "tests/shader_compile_smoke.gd"
deep_check: "before and after pictures of one cave room"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1445 — Implicit derivatives read after a per-pixel discard are undefined: the cave shell discards before its derivative reads
## Goal and scope

Request: the PERF.192 worker's report-only finding of 2026-12-22, judged real by the fresh review (`<storage>/topics/shaders-1221/192-review-r1.md`, F9): cave_shell_top.gdshader (about lines 130-147) discards per pixel (the cut-away dither inside 2x2 blocks, the floor-hole and secret-cut edges) and only then takes derivatives: the parallax fwidth, the stone texture reads, surface_detail's fwidth and palette_albedo's texture(). GLSL 4.60, section 6.4: after a discard in non-uniform control flow, implicit and explicit derivatives are undefined. The track's acceptance (docs/plan/shader-track.md): "The GLSL standard is kept: no undefined operation".
Outcome: no derivative and no implicit-derivative read after a per-pixel discard. The shader decides its discard first and discards at the end of fragment() (or every derivative read moves before the first discard). The other shaders of the tree are checked for the same order (the class), and a check that forbids a discard before a derivative read is added if it can be expressed without reading a file's wording.
Depends on: none. Same shader as PERF.192 and FIX.1436: take it after them.
Constraints: the picture changes only at dithered and cut edges, where today's result is undefined; show a before/after to the user (no look change without the user's look).

Fact and owner: the shaders' own files.

## Acceptance

- cave_shell_top reads no derivative after a per-pixel discard.
- Every other shader of the tree is checked for a discard before a derivative read; each is fixed or listed with its ticket.
- One cut-away cave edge, before and after, shown to the user.

## Validation

Fast: shader_compile_smoke on the three renderers. Deep: one cut-away cave edge picture pair.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the PERF.192 worker's report and its fresh review (F9: "real, worth a P3 ticket"). Not verified on hardware.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker after PERF.192 and FIX.1436 land.
Blockers / unverified: none

## Note 2026-12-24

Parked by the Bugfixing session, 2026-12-24, on the review's advice (close without code). The order is undefined by the GLSL standard, but there is no picture or measurement of harm, and about eleven other shaders have the same order. The tried fix (fix/1445-shell-derivatives-1224 @ 02ed540bdd, not landed) changes the look accepted with FIX.1436 and needs a bake. If harm is ever seen: collect the discard conditions in a bool and discard at the end of fragment() in cave_shell_top.gdshader alone, keep the rock_world gradients, let the test start at the first discard and follow helpers, and measure the cost on a weak chip. Review: storage topics/bugfixing-1223/review-1445.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Undefined derivatives at cut edges, no seen fault.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
