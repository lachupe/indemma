---
id: "FEAT.698"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The lush meadow retains patch shapes across the fade without square lanes", "measurement": "Record matched frame times, memory and cover counts"}
worker_size: "medium"
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "cover_plan_smoke and active_area_smoke, compare 2226 and 2043"
deep_check: "Cross grass fade in both directions and compare near and normal preset costs"
implementers: ["01a2944b-bd5a-7442-af5b-d60c47aa7963", "Land improvement"]
landed: "d85ed13fc05e 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.698 — Shire meadow — layered grass from the player's feet to the next slope
## Goal and scope

The user, 2026-12-20, “Refine this, add additional track for Land improvement” and “You refine, deepseek implements.” See the [Shire reference views and shared acceptance](../../../plan/land-improvement-track.md).

Start here. Capture the three baseline views before changing cover. Work on low and tall grass distribution and the underlying ground colour together. Leave crop placement and terrain heights alone.

Depends on: none
Fact and owner: dressing.player_area in ActiveArea.grows and dial.budget in DistanceDial.budget (ADRs 0065 and 0431).

## Acceptance

- At 2226 short blades and taller seed heads form uneven patches over visible soil. Pull back through the fade and retain the same green and dry patches.
- Open ways at 2043 show no square lanes. Keep the walled door fixture clear and the plough free of meadow growth.

## Validation

Capture rooms: 2226 2043 2229

cover_plan_smoke and active_area_smoke. Compare identical near and normal travel runs for frame time, memory, instance count and settling.

## Decisions and evidence

CoverPlan already places fine and tall grass. CoverClutter fades the normal grass layer from 30 to 40 units. Inspect the transition before changing density.

## Handoff / resume

2026-12-20 · Planning only. DeepSeek implementation and independent review pending. Start with the shared comparison protocol.

## Prototype progress 2026-12-20

DeepSeek Flash via dsh produced the three drafts on e65df207ae. Fresh Codex code review caught mismatched coordinate space, a soil density jump, possible crop spill and weak controls. DeepSeek revised the ownership blend and the tests. The isolated candidate passed 7349 cover checks. Code review cleared the drafts. Matched profiling and in-game verification pending, including exposed grass outside the Shire. Evidence in <storage>/land698/{before,pretest2.log,review3.md}. No landing request.

## First user look 2026-12-20

Prototype branch feat/shire-meadow-698 @ 1e61793d82 pushed, no landing. DeepSeek Flash implemented. Fresh Codex review cleared the final diff. Before e65df207ae and prototype, 7 matched Forward+ views at 11 in <storage>/land698/{before,look}, comparison.png. The two-unit ring in 2226 lost all 39 poses to unmarked way paint. With effective route distance shared by clearance and wear, 39 survive (trace2.log and trace3.log). Marked routes keep clearance. Cover plan 7374 and active area 3253 checks passed. Heads attach along the stem. Still sparse on brown soil, little distance effect. Before and final walk median/p95 ms near 128/171 to 163/225, normal 42/84 to 149/199. Warm consecutive normal repeat 159/202 to 154/193, static peak 5586 to 5594 MiB. See bmetrics, fmetrics, repeat.log. Timing inconclusive. Further work needs continuous short green ground over mixed soil, correct fade, stable travel measurements and user look before expansion. Full gate, formal review and wider coverage pending.

## Second iteration 2026-12-20

User: “Agreed, go on with another grass iteration. Still way too much bare ground. You refine, DeepSeek implements.” Then “Either way - replace grass used right now with something much closer to the actual grass. Right now we have just like a few pieces sticking out of the ground. It must be richer, more realistic”. Compare against 1e61793d82. Require a continuous low layer, natural blade silhouettes and visibly less brown even at eye level. Keep roads, doors and intentional bare ground. No expansion into hill or crop work.

## Second meadow look, 2026-12-20

DeepSeek V4.1 Flash implemented the revised grass on feat/shire-meadow-698 at 51d568b2a0. Independent Codex review cleared the revised geometry, light and near field. Full fine clump has 48 curved blades and 96 low blades. Near shader reads growing grass from picture six and softens mixed loam, far tiles unchanged. Off-screen seven views under <storage>/land698/rich/view, comparison rich/compare.jpg. Green coverage improved, foreground can still thin out and distant hills remain brown. Plough rows and roads clear. Smoke checks passed for cover plan (9824), ground field window (260) and active area (3253, same unbaked fixture errors as before). Generator check clean. Matched nine-step near walk median/p95 163/217 ms vs 163/225, normal 165/239 and 166/206 vs 149/199 and 154/193. Normal ending counts varied 15028 and 11700 vs 12375. Near ending 1949 unchanged. Peak static near/normal 5519/5654 MB vs 5510/5643. Median stream frames 0. Normal walk cost needs attention before wider use. Existing shutdown allocator message also on baseline. Prototype pending visual direction, no landing or gate.

## Third iteration request

Much better. Go on with another iteration. Richer grass in the foreground, more natural variation on the distant hills, and optimize performance. You refine, DeepSeek implements. Then go on with another type - crops, bushes etc.

## Third meadow comparison

DeepSeek V4.1 Flash third grass pass at e4ab3a0424. Independent Codex review cleared the nested distance meshes and the grass-only grade after a correction for crop layers. Eight views including overcast under <storage>/land698/third/grass. Natural olive and green swaths improved on Far Downs. The mapped wasteland remains sparse. Existing far bake unchanged. Same nine-step walk on near median/p95 167.85/228.55 ms vs 163.47/217.37, normal 141.16/182.43 vs 165.27/238.94 and 165.80/206.42. Opening scene primitives near 582522 vs 970937 and normal 785829 vs 1831476. Opening render time rose from 20.68/20.38 to 24.35/29.62 ms. Peak static near/normal 5507/5636 MB vs 5519/5654. Ending 1949 near identical, normal 11278 vs 15028 and 11700. Median settle frames 0. Single runs with differing visible counts do not establish a general frame-time improvement. Same allocator message at exit. Measurements before crop changes.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
