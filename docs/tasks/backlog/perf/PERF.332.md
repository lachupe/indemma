---
id: "PERF.332"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Cost of discard in the model shader on Mobile and OpenGL against the added pipelines"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Pipeline count a plain variant would add, from the warm-up catalogue"
deep_check: "GPU time of opaque and shadow passes in Bree and a forest with and without discard on the laptop"
track: "Shaders"
---

# PERF.332 — Every model shader carries discard for the sight cone: measure what it costs on Mobile and OpenGL before deciding on a plain variant
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 5 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: a number for what the discard in the plain model shader costs on Mobile and OpenGL, and from it a decision.
Depends on: none.
Constraints: 12-21 review finding P2 ("Every model shader can discard"): "A discard-free variant doubles the palette's pipelines: only if a measurement asks for it". The plan lists it under "Left out on the adviser's word: a model shader without discard (doubles its pipelines, gain unmeasured)". The start waits for every pipeline (ADR 0539, 0561), so more pipelines cost start time. This ticket is that measurement, not the variant.

Fact and owner: none changes.

## Acceptance

- GPU time of the opaque and shadow passes in Bree and in a forest, with today's `palette.gdshader` and with a trial copy compiled without the discard, on Mobile (laptop Intel) and OpenGL, same camera.
- The count of extra pipelines a plain variant would add, from the warm-up catalogue.
- A written verdict: keep as is, or a proposal with both numbers for the user.

## Validation

Measurement only: the frame trace of the tour with a trial build; no landing from this ticket.

## Decisions and evidence

- `palette_opaque.gdshaderinc:164-169`: every opaque model pixel tests `sight_cleared(...) || prop_thinned(...)` and may `discard`. For a piece that neither stands free nor is in "sight all" mode the first is always false, and the second only cuts inside the sight cone above knee height (`sight_cone.gdshaderinc` `sight_thinned`). `palette_cut.gdshader` is a separate variant already, for the height cut.
- With discard in the text Godot gives the shader its own depth and shadow fragment (12-21 review F19, `scene_shader_forward_clustered.h:300`) and a tile GPU loses hidden-surface removal for those draws. The review judged "Mobile has no depth pre-pass, so the loss there is smaller".
- Unmeasured either way. The cone is a per-frame global, so a piece cannot swap shaders as it enters the cone without a pipeline for both.
- A cheaper route to look at first (proposal, Fable's): props that can never be thinned (small things under knee height: the test at `sight_thinned` already excludes them per pixel) could use a plain variant by kind, known when the room is built, so the doubling covers a few kinds only.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: build the trial copy and take the two views on the laptop through the pictures-and-tests session
Blockers / unverified: needs laptop time
