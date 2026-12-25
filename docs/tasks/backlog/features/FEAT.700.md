---
id: "FEAT.700"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Standing wheat reads together while plough and orchard stay distinct", "scenario": "Cross planted edges and reload without moving rows or obstructing exits"}
worker_size: "medium"
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "cover_plan_smoke and cover_cells_smoke, inspect 2234 against 2229"
deep_check: "Compare oblique and overhead views across adjoining crops, orchard and wasteland"
implementers: ["01a2944b-bd5a-7442-af5b-d60c47aa7963", "Land improvement"]
landed: "d85ed13fc05e 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.700 — Shire farmland — connected wheat, field margins and orchard groups
## Goal and scope

The user, 2026-12-20, “Refine this, add additional track for Land improvement” and “You refine, deepseek implements.” See the [Shire reference views and shared acceptance](../../../plan/land-improvement-track.md).

Use the reviewed slope and road views. Group wheat visually across adjacent plots. Place edge growth and tree groups only where supported by readings. Keep plot ownership and access rules.

Depends on: FEAT.699 (Relief and road)
Fact and owner: cover.edge_pull in bake/surface/cover_field.py and prop.amount_dial in PiecePlacer.thinning (ADRs 0067 and 0211).

## Acceptance

- The three grain plots read as one stretch of wheat with clear headlands, varied stalk tips and coherent colour from the lane and above.
- The plough stays unsown and the wasteland sparse. Orchard trees stand in groups without blocking exits. Reload and verify stable positions.

## Validation

Capture rooms: 2230 2234 2239 2229 2233 2240

cover_plan_smoke and cover_cells_smoke. Cross the crop margin both ways and compare the elevated view with the close view.

## Decisions and evidence

The seed explicitly continues wheat east and west at 2234. The recently worked field south of it is a different crop. Preserve that distinction.

## Handoff / resume

2026-12-20 · Planning only. DeepSeek implementation and independent review pending. Start with the shared comparison protocol.

## Wheat prototype scope

The user asked “Then go on with another type - crops, bushes etc.” after the third meadow pass. Prototype standing wheat now using current relief and roads. Compare 2230, 2234 and 2239 against the plough, orchard and sparse land. Full grouping and terrain integration still depend on FEAT.699 relief and roads.

## Wheat clearance decision

The user answered “Up to the knee is ok.” on 2026-12-20 when asked about wheat on open walking areas and exits. In the prototype use knee-high wheat there and full growth elsewhere. Keep real marked roads, walled doors and strict margins clear. Other vegetation keeps ADR 0431.

## Standing wheat prototype pending runtime verification

DeepSeek V4.1 Flash implemented fd5bcb867a on feat/shire-meadow-698 after meadow e4ab3a0424. ADR 0447 permits knee-high grain on open walks. Sheaves preserve horizontal footprint when shortened. Marked routes sample existing paint and ways, and distant leaves follow parent stalks. Independent static review cleared route, overhang, attachment and worn-height issues. Pre-wheat six views in <storage>/land698/third/before show bare crosses. No post-change tests or captures under the user gate freeze of 2026-12-20. After clearance run cover_plan_smoke, cover_cells_smoke and active_area_smoke, then exclusive third/crops.sh, compare marked edges and adjoining plots with before and repeat matched route costs. The last active-area job used wheat groundwork and passed 3253 checks with known unbaked fixture diagnostics before final path revisions. No orchard grouping, terrain reshaping or landing.

## Field margin bush prototype

The user asked on 2026-12-20 “Go on with bushes while testing is frozen. You refine, DeepSeek implements. Once the freeze is lifted, verify both wheat and bushes and show me the before and after.” DeepSeek owns the three common green rustic shrub roles. Aim for asymmetric crowns and small sunlit leaf sprays with existing positions and spacing. Keep the same single surface, light and far detail paths and walking clearance. Compare model rows and farmland views under identical cameras after explicit test clearance. Shared roles may appear outside farmland.

## First wheat look and bush review

2026-12-21. User on seeing the eye-level wheat comparison “This looks great.” The user asked if anything had landed. Six commits remain on feat/shire-meadow-698 at 26a8a441ed. DeepSeek corrected bush leaf normals and reduced anchor selection to one scan. Independent static review cleared the change. cover_plan_smoke 10587, cover_cells_smoke 14 and active_area_smoke 3253 passed, with existing unbaked fixture diagnostics in active area. Twelve views captured in <storage>/land698/bush/after. Knee-high wheat fills the middle, marked crossing stays clear. Visible furrows remain from above. Bush comparison and timing pending. No acceptance inferred for bushes or wider rollout.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
