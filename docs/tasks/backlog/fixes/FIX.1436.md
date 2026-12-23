---
id: "FIX.1436"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/shader-track.md"
verification: {"visual": "rooms 109506 (marble against 109507's granite), 109641 (against 109642's limestone) and the one-stone wall 773, PERF.192 tip against FIX.1436 tip: no thin line where the stones meet, and any change on the one-stone wall is shown and judged by the user"}
fast_check: "shader_compile_smoke on the three renderers; the GPU kit's FIX-against-PERF report with minified textures"
deep_check: "the look pairs and the bench (textureGrad cost on the weak chip)"
landed: "bfc44c6163c6 2026-12-23"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
review: {"reviewer": "independent review agent of Laptop Stabilization", "model": "opus", "day": "2026-12-23", "sha": "49c26510f5a8", "verdict": "land", "check": ["test_shader_branch_sampling.py"], "source": "fresh read-only review 2026-12-23 on origin/main 4b883223d7; named test passes there and fails without the fix", "landed": "bfc44c6163c6 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1436 — The cave shell reads its second stone with texture() inside a per-pixel branch: an undefined mip level, thin seams possible
## Goal and scope

Request: the shader audit, <storage>/topics/shader-audit-1222/findings.md ("Small ones": cave_shell_top.gdshader:164-169 reads the second stone with `texture()` in a per-pixel branch, a rule broken, the class of the old review's F4; may show as thin seams). The track's acceptance: "The GLSL standard is kept: no undefined operation".
Outcome: the second stone is read with its gradients taken outside the branch (textureGrad), so its mip level is defined on every GPU.
Evidence: cave_shell_top.gdshader:164-169. A texture() with implicit derivatives inside control flow that changes from pixel to pixel has an undefined mip level (GLSL ES 3.00 and Vulkan rules); drivers differ, and the result can be thin seams along the branch's edge.
Depends on: none; one worker with the cave overlays ticket filed beside this (same shader).
Constraints: the picture changes only where today's is undefined (seams): show the before/after of one cave wall to the user.

Fact and owner: the shader's own file.

## Acceptance

- No texture() with implicit derivatives inside a per-pixel branch in cave_shell_top.
- One cave wall view before and after, shown to the user.

## Validation

Fast: shader_compile_smoke. Deep: one cave wall picture pair.

Capture rooms: 109506 109641 773

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: one worker with the cave overlays ticket.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Note 2026-12-22

Worker's tip 8f929fcfd4 on fix/1436-cave-second-stone-1222, on top of PERF.192 27be70fe88. Both stones are now read with textureGrad, with dFdx/dFdy of rock_world taken once outside share < 0.995. The first stone moved to textureGrad too, so there is one API and both stones read the same mip at a seam; the cost is a possible 1-LSB change by gradient rounding. Look pair for the user: room 34296 (A Marble Tunnel), where its marble meets the basalt of 34297 (Western Gathering Hall), PERF.192 tip against FIX.1436 tip, first person and orbit. Fresh review running. Capture rooms: 34296

## Note 2026-12-22

Fresh review r1 (storage topics/shaders-1221/192-review-r1.md): LAND AFTER FIXES. F3: rooms 34296, 34297 and 34285 are not cave-shell rooms (no shell_room piece in either bake store), so they would show nothing of this fix. The look rooms are now 109506 Marble Wall against 109507 Rubble-strewn Grotto (space:the-troll-warrens), 109641 Rocky Shelter against 109642 Limestone Corridor (space:the-trollshaws), and the one-stone wall 773 for the first stone's change (F5). F4: the kit's textures are magnified, so its FIX-against-PERF report cannot see texture() against textureGrad until the pixel spacing grows. F5: the gradients are right for every projection, and textureGrad for both stones is the right choice (one API). The first stone may move by more than rounding (fine against coarse derivatives), so the look includes a one-stone wall and the bench times the cost on the weak chip. The second stone's branch covers broad areas near a room of another stone, not only a seam line.

## Note 2026-12-22

2026-12-22 05:31, lead: glbench at 1280x720, 20 draws, caches off. c60d6d465b against PERF.192 d16e58bda9: +0.05-0.06 ns per pixel (+1 %) in every scene on the weak chip (textureGrad for both stones); RTX within noise. File: <storage>/topics/shaders-1221/192/bench_weak.jsonl (side f).

## The user said yes, 2026-12-23

Shown the before/after pairs of 109506, 109641 and 773 (c60d6d465b against PERF.192): almost the same, grain shifts slightly, no seam on either side on the RTX. The user: "Yes, land it". Branch land/cave-stone-1223, on land/shader-cheap-1223.

## Verification 2026-12-23: failed

The landing 5e8290b9a6e2 names it in a `Fixes:` trailer, but its rooms (109506 109507 34296) printed the same before and after the package (tools/room_changes.py show FIX.1436): an unchanged room cannot pass, so it is open again.

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NEEDS-TEST fix: bfc44c6163 (cave_shell_top.gdshader uses textureGrad, read on main); why: no test fails on texture() with implicit gradients in a branch. Test: a tree check forbidding texture() in a per-pixel branch of cave_shell_top. The user saw the pairs and said "Yes, land it" (2026-12-23). The record's "Verification 2026-12-23: failed" comes from unchanged room prints, which a shader change cannot move.

## Note 2026-12-23

The 'Verification 2026-12-23: failed' is void: the landing 5e8290b9a6e2 baked nothing and a shader cannot move a room print (FIX.1571). Still missing: an independent review on the record and a named check.

## Independent review 2026-12-23 · 49c26510f5a8 · independent review agent of Laptop Stabilization

- reviewer: independent review agent of Laptop Stabilization
- model: opus
- day: 2026-12-23
- sha: 49c26510f5a8
- verdict: land
- check: test_shader_branch_sampling.py
- source: fresh read-only review 2026-12-23 on origin/main 4b883223d7; named test passes there and fails without the fix
- recorded_by: unregistered
