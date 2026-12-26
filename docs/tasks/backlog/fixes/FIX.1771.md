---
id: "FIX.1771"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Shader"
verification: {"visual": "At 1911 the dirt road shows single puddles with closed outlines and no veins"}
topic_plan: "self"
fast_check: "test_land_shader.py"
deep_check: "shader_compile_smoke"
stage: "handed-over"
branch: "fix/road-puddles-1226"
worktree: "mume3d-216-p2"
stage_note: "At 0790c25582bc4717dbad8bfbff5ff158044570c5: landing gate passed; size 5752/5564/5584 of 6000; pictures of 1911, 5150, 118037, 117097. Puddles are closed and single; on fully soaked dirt about half the water lies in the ruts (chance would be a quarter), half soaked about 36 %. Shader only, no bake."
assignment: {"session": "fbdd83b1-4529-51e6-b165-46e239402316", "name": "Shader", "machine": "archalpha", "worktree": "mume3d-216-p2", "branch": "fix/road-puddles-1226", "started": "2026-12-26T02:31:44Z"}
implementers: ["Shader", "fbdd83b1-4529-51e6-b165-46e239402316"]
review: {"reviewer": "independent reviewer (fresh context)", "model": "opus", "day": "2026-12-26", "sha": "0790c25582bc", "verdict": "land", "check": ["shader_compile_smoke"], "source": "storage/topics/shaders-1221/puddles/review.md", "topic": {}, "recorded_by": "fbdd83b1-4529-51e6-b165-46e239402316"}
---

# FIX.1771 — Puddles on dirt roads are drawn as a net of thin veins (Hobbiton 1911)
## Goal and scope

Request: found by the Shaders track on the landed world of 2026-12-26 (nb2256): Hobbiton's dirt road (1911) shows a dense blue-grey net of thin veins along its whole length instead of puddles.
Outcome: a muddy unpaved way stands in single puddles, most of them in its ruts. No other change of the way; no bake.
Constraints: PERF.216, the land's shaders at most 6,000 instructions; the water's share per road surface and condition stays about what road_wear.gdshaderinc states.

Fact and owner: none new.

## Acceptance

Capture rooms: 1911, 5150, 118037, 117097

- At 1911 from the middle distance the road shows single puddles with closed outlines, no veins.
- Paved ways (5150, 118037) keep their stones; their wet patches change shape in the same way.
- tools/land_shader_size.py --gate passes.

## Validation

test_land_shader.py, shader_compile_smoke; pictures of 1911, 5150, 118037 and 117097 before and after.

## Decisions and evidence

Cause: way_look() cut the pools from the noise's third channel, which is a net of ridges. The old land shader did the same, drawn fainter. Cure: the first channel at 8 units, one height for road and ruts. Drawn offline first: <storage>/topics/shaders-1221/puddles/.

## Handoff / resume

Updated: 2026-12-26 (Europe/Berlin)
Implemented: fix/road-puddles-1226
Validation: size 5,752 / 5,564 / 5,584; pictures to come

## Independent review 2026-12-26 · 0790c25582bc · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: 0790c25582bc
- verdict: land
- check: shader_compile_smoke
- remaining: No test sees the veins; the look is proven by pictures and sampling. Mud, stony and ruined ways are sampled only, not drawn.
- source: storage/topics/shaders-1221/puddles/review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · 0790c25582bc · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: 0790c25582bc
- verdict: land
- check: shader_compile_smoke
- source: storage/topics/shaders-1221/puddles/review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Note 2026-12-26

Limits of the proof: shader_compile_smoke only shows that the shader compiles; no test sees the veins, the look rests on the pictures and sampling. Mud, stony and ruined ways were sampled, not drawn. Final cure also shifts unpaved wetness toward the ruts (0.1 across, 0.45 in ruts).
