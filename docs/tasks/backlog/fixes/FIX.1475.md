---
id: "FIX.1475"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "two captures of one list on one commit with far land and sea in view after a camera move: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/test_land_bind.py (only the far pin writes land_clock)"
deep_check: "pinA and pinA2 with far land and sea after a camera move: every view max 0 or a scattered 1"
landed: "044298aaec36 2026-12-23"
landed_work: "18281949d3a7"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shader", "Shaders track", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"]
review: {"reviewer": "reviewer", "model": "sonnet", "day": "2026-12-23", "sha": "18281949d3a7", "verdict": "land", "check": ["test_land_bind.py"], "remaining": "ticket-1 captures pinA/pinA2 (capture_diff --threshold=0) and ticket-2 the user's look of the far sea", "source": "/home/aza/mume/storage/topics/shaders-1221/landed-1223-review.md", "landed": "044298aaec36 2026-12-23", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1475 — The far land's shader clock runs on real time: captures of far land and sea differ between runs
## Goal and scope

Request: the user, 2026-12-21 (workspace instructions, "Machine time"): "Be tripple careful with teh screenshots." Found by FIX.1474's worker while searching the class of the capture hour drift (<storage>/topics/shaders-1221/1474-notes.md, finding 1), checked by the Shaders track lead by reading.

What happens: LandBake.frame() (src/runtime/world/land_bake.gd, `LandBind.clock(fmod(float(Time.get_ticks_msec()) * 0.001, rollover))`) sets the global shader parameter `land_clock` every frame from the wall clock. The far land's shader (src/shared/world/shaders/world_terrain_body.gdshaderinc: the mottle at :124 and :384, sea_waves at :385 and :388, sea_surf at :396) animates with it. The shader's own TIME follows the engine's frame steps, so a capture under a fixed step pins it (FEAT.381: shots on a 240-frame boundary, TIME wrapping at that period). `land_clock` does not follow the frame steps: two captures of the same view on one commit draw the far land's mottle, sea waves and surf at different phases, by machine load.

Why it matters: every before/after capture with far land or sea in view differs between runs, so a "same picture" judgment (the Shader session's 1-step threshold, 2026-12-22) cannot be made on those views; PERF.185 (water) and PERF.179 (ground) depend on such views.

Outcome (corrected 2026-12-22 after review r2, <storage>/topics/shaders-1221/1475-review-r2.md): only the producer (world_terrain_bake.gdshader, through world_terrain_body.gdshaderinc) reads `land_clock`, and LandBake draws each tile's passes once (SubViewport.UPDATE_ONCE); the rings draw world_terrain_sampled.gdshader. So in play a far tile's sea, surf and mottle are a still, frozen at the wall clock of the frame the tile was drawn, and that frame depends on load. The game's producer takes the far harness's pin (LandTable.FAR_GLOBALS land_clock, as bake/steps/far_tiles.gd binds it): every tile is drawn at the same clock, in every run and through redraws. The first form (a frame clock equal to TIME, 23312cf743 and 86226ba0d3) is reverted on the branch: no shot read it at the shot's frame.

Constraints: no change of look or speed in play. The land bake's own passes keep whatever clock they need (read why `land_clock` exists before removing it). Same class, smaller, recorded here for the same branch if cheap: the sky dome's cloud_offset and darkness_offset accumulate over a run (sky_dome.gd), and fx_player.gd runs effects on real time; each only shows with clouds, the Darkness or an effect in view.

Fact and owner: the far land's animation clock (src/shared/map/land_bind.gd clock(); src/runtime/world/land_bake.gd frame()).

## Acceptance

- Two captures of one list on one commit, with far land and sea in view after a camera move (tiles drawn in the run), agree: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0).
- In play every far tile's sea, surf and mottle are drawn at the far levels' pin, the same on every tile and through redraws; any difference a picture shows against before goes to the user's look.
- Nothing in src or tools writes `land_clock` but that pin (a forbid rule in tests/test_land_bind.py).

## Validation

Fast: tests/test_land_bind.py (the forbid rule: every LandBind.clock call passes the far pin). Deep: two captures of one list on one commit (pinA, pinA2) with far land and sea in view after a camera move: every view max 0 or a scattered 1 step.

## Decisions and evidence

- 2026-12-22 review r2 (fresh, xhigh): HOLD on 86226ba0d3: the frame clock is read by no ring; the fix pins the producer to FAR_GLOBALS. The lead checked it (world_terrain.gd:4, the only reader is the producer's include, draw_pass sets UPDATE_ONCE). The first review and the lead's own check had taken land_clock for a live clock.
- 2026-12-22: filed by the Shaders track lead beside FIX.1474 (the capture console pins the world hour, tools only). This one needs game code, so it is its own ticket; both are cherry-picked onto the same-picture capture checkouts before their re-takes.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker (Opus, medium), two reviews, then the A/A' proof together with FIX.1474.
Blockers / unverified: why the far land has its own clock and not TIME (the land bake's passes may need a frozen clock).

## Independent review 2026-12-23 · 18281949d3a7 · reviewer

- reviewer: reviewer
- model: sonnet
- day: 2026-12-23
- sha: 18281949d3a7
- verdict: land
- check: test_land_bind.py
- remaining: ticket-1 captures pinA/pinA2 (capture_diff --threshold=0) and ticket-2 the user's look of the far sea
- source: /home/aza/mume/storage/topics/shaders-1221/landed-1223-review.md
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
