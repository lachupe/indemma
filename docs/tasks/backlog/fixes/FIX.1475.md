---
id: "FIX.1475"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Shaders track"
topic_plan: "docs/plan/shader-track.md"
fast_check: "a capture of one far-sea view twice in one list, 240 frames apart: the two pictures are equal"
deep_check: "two captures of one list on one commit (A, A'), far land and sea in view: every view max 0 or a scattered 1 step"
verification: {"measurement": "two captures of one list on one commit with far land and sea in view: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)", "scenario": "in play the far sea's waves and surf move at the same speed as before"}
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "in-progress"
branch: "fix/1475-land-clock-1222"
worktree: "mume3d-land-clock-1475"
stage_note: "worker on the far land's clock"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-land-clock-1475", "branch": "fix/1475-land-clock-1222", "started": "2026-12-22T07:33:18Z"}
---

# FIX.1475 — The far land's shader clock runs on real time: captures of far land and sea differ between runs
## Goal and scope

Request: the user, 2026-12-21 (workspace instructions, "Machine time"): "Be tripple careful with teh screenshots." Found by FIX.1474's worker while searching the class of the capture hour drift (<storage>/topics/shaders-1221/1474-notes.md, finding 1), checked by the Shaders track lead by reading.

What happens: LandBake.frame() (src/runtime/world/land_bake.gd, `LandBind.clock(fmod(float(Time.get_ticks_msec()) * 0.001, rollover))`) sets the global shader parameter `land_clock` every frame from the wall clock. The far land's shader (src/shared/world/shaders/world_terrain_body.gdshaderinc: the mottle at :124 and :384, sea_waves at :385 and :388, sea_surf at :396) animates with it. The shader's own TIME follows the engine's frame steps, so a capture under a fixed step pins it (FEAT.381: shots on a 240-frame boundary, TIME wrapping at that period). `land_clock` does not follow the frame steps: two captures of the same view on one commit draw the far land's mottle, sea waves and surf at different phases, by machine load.

Why it matters: every before/after capture with far land or sea in view differs between runs, so a "same picture" judgment (the Shader session's 1-step threshold, 2026-12-22) cannot be made on those views; PERF.185 (water) and PERF.179 (ground) depend on such views.

Outcome: the far land animates on the same clock as the shader's TIME (the engine's frame steps), so a fixed-step capture draws it the same in every run; in play its waves and surf move as before. Whether the shader reads TIME directly (and `land_clock` goes) or `land_clock` follows the frame steps is the implementer's call, with the reason in the commit.

Constraints: no change of look or speed in play. The land bake's own passes keep whatever clock they need (read why `land_clock` exists before removing it). Same class, smaller, recorded here for the same branch if cheap: the sky dome's cloud_offset and darkness_offset accumulate over a run (sky_dome.gd), and fx_player.gd runs effects on real time; each only shows with clouds, the Darkness or an effect in view.

Fact and owner: the far land's animation clock (src/shared/map/land_bind.gd clock(); src/runtime/world/land_bake.gd frame()).

## Acceptance

- Two captures of one list on one commit, with far land and sea in view, agree: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0).
- In play the far sea's waves, surf and the land's mottle move at the same speed as before.
- No other reader of `land_clock` is left on the wall clock.

## Validation

Fast: a capture of one far-sea view twice in one list, 240 frames apart: the two pictures are equal. Deep: two captures of one list on one commit (A, A'), far land and sea in view: every view max 0 or a scattered 1 step.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead beside FIX.1474 (the capture console pins the world hour, tools only). This one needs game code, so it is its own ticket; both are cherry-picked onto the same-picture capture checkouts before their re-takes.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker (Opus, medium), two reviews, then the A/A' proof together with FIX.1474.
Blockers / unverified: why the far land has its own clock and not TIME (the land bake's passes may need a frozen clock).
