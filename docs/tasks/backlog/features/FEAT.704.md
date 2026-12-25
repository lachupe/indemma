---
id: "FEAT.704"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Fuller meadow, knee-height wheat across walks and irregular shrub silhouettes"}
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "cover_plan_smoke and ground_field_window_smoke"
deep_check: "Compare 2226, 2234, planted edges and bush lineup"
implementers: ["01a2944b-bd5a-7442-af5b-d60c47aa7963"]
landed: "57f9723bfc4a 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.704 — Shire release vegetation — fuller meadow, knee-high grain on walks and leafy shrubs
## Goal and scope

The user on 2026-12-21 asked “Submit all for landing, notify the bake session, that this must be part of the release, even after the tests”. Include all six vegetation commits from the meadow (FEAT.698) and farmland (FEAT.700) prototypes. Their wider terrain, orchard and valley comparisons remain separate. The user allowed “Up to the knee is ok.” on open grain walks. Follow ADRs 0067, 0431 and 0447.

Fact and owner: land.growth and cover.edge_pull remain baked inputs. CoverSettle consumes the existing cover and painted routes. CoverPlan and CoverClutter draw the grass and wheat. NatureMeshes.bush_mesh builds cached green shrub detail. Cover codecs share the existing generator. No map changes.

## Acceptance

- Short grass fills ordinary meadow walks and stays off marked roads. Grain crosses open walks at knee height while leaving marked ways visible. Preserve plough and sparse land.
- Three green bush roles have uneven crowns and close leaf sprays. Keep reduced and far rendering and existing clearance.

## Validation

cover_plan_smoke, ground_field_window_smoke, cover_cells_smoke and active_area_smoke. Compare 2226 and 2234 with the adjacent fields, plough and waste. Inspect the bush lineup at fixed lighting.

## Decisions and evidence

DeepSeek V4.1 Flash implemented all six commits. Independent static review cleared grass, wheat and shrubs after corrections. The user on the wheat comparison said “This looks great.” See the source tickets for timing caveats, images and known fixture messages. Release inclusion requested explicitly.

## Handoff / resume

Updated: 2026-12-21 CET
Commit: 26a8a441ed before release merge
Implemented: six meadow, crop and shrub commits
Validation: 13854 focused checks premerge and twelve views in <storage>/land698/bush/after
Next action: Gate on release main and submit to manual coordinator
Blockers / unverified: Dedicated bush comparison and combined travel cost pending.

## Release comparison sites

Capture rooms: 2226 2234 2230 2239 2229 2240

## Release proof and boundaries

The coordinator included 5db442f6d2 in win1300-1221 and accepted FIX.1319 unloaded door clearance at 9143982ec8 after that package. On 2026-12-21 the full-detail lineup rendered using synchronous meshes and the previous material and shape settings for the before row. See <storage>/land698/bush/real/bushes.png and visual-review.md. The new leaves and greener sides are visible, with angular cores remaining. One surface each, near triangles up by 160, 192 and 176. Reduced triangle counts unchanged. The earlier placeholder rows were invalid. Framing shifts slightly across rows. The user has seen the prototype field and meadow comparisons. The lineup alone cannot prove the in-world transition or travel performance. The package is still awaiting publication.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-21. The source names no SHA. Verdict: "cleared merge", followed by a correction of one function after the gate. Original: status board, message 64f540d521da, from session 01a2944b-bd5a-7442-af5b-d60c47aa7963.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the grain or meadow at the height the words name: all 24 views are high top-down. In 2234-close, 2230-close and 2239-close the player stands in the grain fields on flat painted yellow-green stripes with only scattered wheat clumps (one clump in 2239-close); no standing grain is seen around the player on the walk, and knee height cannot be read from above. 2226-close shows green turf with sparse blades, not a visibly fuller meadow. The green shrubs (2234-close, 2230-close, 2226-play-north) are small in frame; their close leaf sprays are not readable.
Missing view: rooms 2234 and 2239, eye height standing on the walk inside the grain field, looking along the rows (grain at the knee, marked ways still visible); room 2226, eye height across the meadow walk; a close eye-height view of the green shrubs by the fields in 2234
Capture plan: f8c1cb41d9cfa8dacd4be368f82df6761e88683a5c8c69dba96c0dbf6b705352

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
