---
id: "FIX.1489"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No dot grid on trunks, walls or props in front of the figure at a low camera in Mirkwood 8778 at 100 and 75 percent; figure, routes and occupants as visible as before"}
topic_plan: "self"
fast_check: "shader_compile_smoke, foliage_clear_rules_smoke, closer_sight_smoke"
deep_check: "pictures of 8778 before and after, and GPU time of the palette shaders"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "4a317362f8c0 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Note 2026-12-24

Branch fix/1489-refix-1224 @ e1039bb87d, pushed, not handed over for landing (no gate record). Changed: sight_cleared(), the house opening (palette_both, bayer4 removed) and the cave shell's cut use the crowns' leaves_out(), moved to palette.gdshaderinc; no 4x4 pattern left in them. Unrun: everything - shader compile, shader_compile_smoke, foliage_clear_rules_smoke, closer_sight_smoke, landscape_view_rules_smoke, gate, pictures of 8778 at 100 and 75 percent, GPU time. To look at: share left out at cone edges is only approximately as before; 0.3 m gap size on walls and trunks; cost of the noise on every palette shader. Likely merge contact: fix/1247 (palette_canopy), fix/1445 and fix/1251 (cave_shell_top). The record's next action said to build when the Bree plan allows; built on the coordinator's assignment.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
