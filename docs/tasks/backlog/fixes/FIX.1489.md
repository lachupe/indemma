---
id: "FIX.1489"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"visual": "No dot grid on trunks, walls or props in front of the figure at a low camera in Mirkwood 8778 at 100 and 75 percent; figure, routes and occupants as visible as before"}
topic_plan: "self"
fast_check: "shader_compile_smoke, foliage_clear_rules_smoke, closer_sight_smoke"
deep_check: "pictures of 8778 before and after, and GPU time of the palette shaders"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1489-refix-1224"
worktree: "mume3d-refix-f"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-f", "branch": "fix/1489-refix-1224", "started": "2026-12-24T18:32:37Z"}
---

# FIX.1489 — Trunks, walls and props open in front of the figure as a grid of dots
## Goal and scope

Request: found by the review of [FIX.1346, dots in tree crowns](FIX.1346.md), 2026-12-22 (`<storage>/topics/bree-finish/crown-review.md`, section 3). Not asked for by the user.
Outcome: what stands between a low camera and the figure opens without a grid of dots, as crowns do since FIX.1346.
Constraints: The share left out and the figure's visibility stay as they are. No new shader compile in play. The change reaches every palette shader, so its GPU time is measured.

## Acceptance

- At a low camera in Mirkwood (8778) no dot grid shows on trunks, walls or props in front of the figure, at 100 and 75 percent.
- The figure, routes and occupants stay as visible as now.

## Validation

shader_compile_smoke, foliage_clear_rules_smoke, closer_sight_smoke. Pictures of 8778 at a low tilt before and after, once pictures are wanted again.

## Decisions and evidence

Cause, read in code: `sight_cleared()` in `palette.gdshaderinc` still uses the 4x4 screen pattern. Users: `palette_opaque.gdshaderinc`, `palette_both.gdshader`, `palette_cutout.gdshader`. The same pattern stands in `cave_shell_top.gdshader`. Starting point: `leaves_out()` of FIX.1346.

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build it when the Bree plan allows
Blockers / unverified: none

## Capture

Capture rooms: 8778
