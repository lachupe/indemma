---
id: "FIX.1436"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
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

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: one worker with the cave overlays ticket.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.
