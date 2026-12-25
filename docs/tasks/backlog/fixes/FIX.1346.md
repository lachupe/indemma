---
id: "FIX.1346"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No dot grid in Mirkwood, still and moving"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "graphics_settings_smoke"
deep_check: "Forest pictures and a slow sweep at 100 and 75 percent"
implementers: ["20fc4e28-ddee-4260-b159-8c08b483f308", "3b786bc1-5468-50ca-bf93-782cf7ba770d", "Crown dots", "Graphics"]
landed: "41d0abe10a69 2026-12-23"
landed_work: "8029ebd0711c"
review: {"reviewer": "Crown merge look 2026-12-22", "model": "sonnet", "day": "2026-12-22", "sha": "8029ebd071", "verdict": "land", "check": ["shader_compile_smoke", "foliage_clear_rules_smoke", "closer_sight_smoke"], "remaining": "Not looked at: a climb, Mobile. Trunks, walls and props keep the old pattern: FIX.1489.", "source": "<storage>/topics/bree-finish/crown-review.md; merge look by a fresh reader, 2026-12-22", "topic": {}, "recorded_by": "20fc4e28-ddee-4260-b159-8c08b483f308", "landed": "41d0abe10a69 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1346 — Opened tree crowns show as a dot grid in forests instead of fading out
## Goal and scope

Request: the user, 2026-12-21, on "I'd look at the crown dots right after it, since they are the worst fault in forests": "Yes, please." A slice of [FEAT.624, advanced graphics](../features/FEAT.624.md).

Outcome: where crowns open over the player or the view, they fade cleanly. No grid of dots over ground, trunks and shadows.

Today: `palette_canopy.gdshader` (`OPEN_FAR` 0.45, a 4x4 Bayer discard) keeps a share of the crown's pixels at a fixed pattern, so a wide part of the forest shows dots. In two forest views 64 to 74 % of the 16-pixel blocks held the pattern.

The session "Shaders track" asked to be told before that shader changes, and agreed to ask here in turn.

## Acceptance

- In Mirkwood (8778) from the play camera no dot grid shows at 100 % and at 75 %, still and moving.
- The player, routes and occupants under the crowns stay as visible as now.
- No new shader compile in play, and forest GPU time does not rise noticeably.

## Validation

Capture rooms: 8778, 20326

Pictures before and after, still and in a slow sweep (`tools/edge_trial.gd`).

## Decisions and evidence

- Anti-aliasing does not cure it (FEAT.706, Forward+ pictures at 75 %): SMAA and MSAA 2x leave the dots, FXAA only fades them.
- The cause is read from the shader and the pictures. The replacement is not chosen yet.

## Handoff / resume

Updated: 2026-12-21, Europe/Berlin
Commit: none
Implemented: nothing
Next action: see the acceptance
Blockers / unverified: none

## Handoff 2026-12-22, cure written, pictures to judge

Commit: fix/crown-dots-1346 @ 81b788b1ad (one file, src/runtime/world/shaders/palette_canopy.gdshader). Cause: MapExplorer sends canopy_open from the camera's tilt; the shader left out 0.9 of the crown near the figure and a constant 0.45 far off, chosen 2026-09-26 (92a431f673 in the archived repository) so that a far wood still reads as a wood. The share was thinned by a 4x4 screen pattern, which shows as dots wherever a wide area holds a middle share. The leaves' sight cone and closing thickets (ADR 0311) used the same pattern. Cure: the far share and the cone's shares are unchanged; near the figure crowns open wholly. What is left out is leaf-tuft noise read where the line of sight meets a level plane at crown height (for the cone, at the figure), so all layers on one line of sight open together. Opaque pass, no new uniform, shader file or variant. Not taken: alpha blending (every crown would enter the sorted transparent pass), noise fixed to the leaves (two crowns at 0.45 would leave about 0.2 of the ground in view), blue noise (still specks of a pixel), far crowns left whole (hides routes and occupants). Validation: the pattern's distribution and look were simulated outside the game (share 0.45 gives 0.447 open; a figure-sized spot under far crowns is under 15 percent visible in 0.3 to 5 percent of places at play zoom, never before). Functions compile as GLSL 450 and 300 es. Python shader tests pass. Godot tests queued behind package release030 as job crown1346-tests, no result yet. Next action: read that job's result, then the picture order <storage>/topics/bree-finish/crown-order.txt. Unverified: every picture, GPU time, the real renderers, walking, cut trunks seen from above.

## Review 2026-12-22

Cure written on fix/crown-dots-1346 @ 81b788b1ad: leaf tufts left out along the line of sight in place of the 4x4 screen pattern. Independent review: pictures may be taken, landing waits for pictures, GPU time and the queued Godot tests. Open for the pictures: do holes slide on turn, tilt and zoom; do trunks near the figure look bare (then back to 0.9 near the figure). Trunks, walls and props still use the 4x4 pattern in the sight cone at a low camera, a separate fault. Findings in <storage>/topics/bree-finish/crown-review.md. This replaces the older 'Implemented: nothing' above.

## Handover 2026-12-22

Pictures of 81b788b1ad taken: no dot grid in the 13 looked at, the character stays visible, some loose leaf scraps above big trunks. Open: compare m0, yaw1 and yaw2 at full size for holes that slide. No picture of the old shader in the same views. Context: docs/plan/bree-finish.md, Handover.

## Independent review 2026-12-22 · 81b788b1ad · Crown review 2026-12-22

- reviewer: Crown review 2026-12-22
- model: opus
- day: 2026-12-22
- sha: 81b788b1ad
- verdict: land
- check: shader_compile_smoke, foliage_clear_rules_smoke, closer_sight_smoke
- remaining: Not looked at: a climb, Mobile. Trunks, walls and props keep the old pattern in the sight cone.
- source: <storage>/topics/bree-finish/crown-review.md
- recorded_by: unregistered

## Independent review 2026-12-22 · 8029ebd071 · Crown merge look 2026-12-22

- reviewer: Crown merge look 2026-12-22
- model: sonnet
- day: 2026-12-22
- sha: 8029ebd071
- verdict: land
- check: shader_compile_smoke, foliage_clear_rules_smoke, closer_sight_smoke
- remaining: Not looked at: a climb, Mobile. Trunks, walls and props keep the old pattern: FIX.1489.
- source: <storage>/topics/bree-finish/crown-review.md; merge look by a fresh reader, 2026-12-22
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NEEDS-TEST fix: 81b788b1ad, 8029ebd071 (shader only); why: the named smokes (shader_compile, foliage_clear_rules, closer_sight) got no case for it and would pass with the 4x4 pattern. Test: render an opened crown at share 0.45 and fail if the holes repeat on a 4x4 screen grid (needs Godot with a renderer). Review also left: climb, Mobile not looked at; trunks/walls are FIX.1489.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
