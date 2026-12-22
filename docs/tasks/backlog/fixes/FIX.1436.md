---
id: "FIX.1436"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Shaders track"
topic_plan: "docs/plan/shader-track.md"
verification: {"visual": "room 34296 where marble meets basalt (34297): the stone seam shows no thin line and the rest of the wall is unchanged, PERF.192 tip against FIX.1436 tip; the user looks"}
fast_check: "shader_compile_smoke on the three renderers; the GPU kit's FIX-against-PERF report"
deep_check: "the look pair at 34296 and the bench (textureGrad cost on the weak chip)"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "in-progress"
branch: "fix/1436-cave-second-stone-1222"
worktree: "mume3d-cave-192"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-cave-192", "branch": "fix/1436-cave-second-stone-1222", "started": "2026-12-22T03:54:03Z"}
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

Capture rooms: 34296

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: one worker with the cave overlays ticket.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Note 2026-12-22

Worker's tip 8f929fcfd4 on fix/1436-cave-second-stone-1222, on top of PERF.192 27be70fe88. Both stones are now read with textureGrad, with dFdx/dFdy of rock_world taken once outside share < 0.995. The first stone moved to textureGrad too, so there is one API and both stones read the same mip at a seam; the cost is a possible 1-LSB change by gradient rounding. Look pair for the user: room 34296 (A Marble Tunnel), where its marble meets the basalt of 34297 (Western Gathering Hall), PERF.192 tip against FIX.1436 tip, first person and orbit. Fresh review running. Capture rooms: 34296
