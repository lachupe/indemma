---
id: "FEAT.712"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The user picks the light from before and after pictures of five places"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "lighting_smoke"
deep_check: "Five places by day, dusk and night on Forward+ and Mobile"
implementers: ["20fc4e28-ddee-4260-b159-8c08b483f308", "3b786bc1-5468-50ca-bf93-782cf7ba770d", "Graphics", "Graphics review"]
landed: "e7f8ece94e0f 2026-12-22"
landed_work: "65604dfe613f"
review: {"reviewer": "Daylight review 2026-12-22", "model": "opus", "day": "2026-12-22", "sha": "65604dfe61", "verdict": "land", "check": ["lighting_smoke"], "remaining": "Not looked at after the fix: dusk ramp, cloud at noon, prop shadows on rock while crossing a mouth.", "source": "<storage>/topics/light712/review-half.md; last look: test-only change, equivalent", "topic": {}, "recorded_by": "20fc4e28-ddee-4260-b159-8c08b483f308", "landed": "e7f8ece94e0f 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.712 — Daylight uses its full brightness range: sun, fill, land and water recalibrated together, judged from five places
## Goal and scope

Request: the user, 2026-12-21, on "Should I start recalibrating the light after this?" (before and after pictures of five places, nothing lands before the user has judged them): "Yes, please." A slice of [FEAT.624, advanced graphics](FEAT.624.md).

Outcome: daylight looks like daylight. Sunlit walls and grass are bright, shade stays readable, and the picture uses its whole range.

Today (measured on existing clear daytime captures): the brightest 1 % of pixels sit at 139 to 170 of 255, shaded crowns at about 10 to 20. Owners: `src/runtime/render/map_lighting.gd` (sun 0.74, `ENHANCED_SUN_BOOST` 1.00) and `src/runtime/render/graphics_settings.gd` (`ENHANCED_TONEMAP_WHITE` 4.5 while the AgX white, `tonemap_agx_white`, is never set). The land and the water are lit apart from the sun and must follow.

Excluded: night and indoor levels beyond what keeps them as they are; lamp shadows; new light effects.

## Acceptance

- Five fixed places, before and after at the same pose, hour and weather: the brightest sunlit surfaces come clearly nearer white without clipping, and shade keeps its detail.
- Land, water, buildings and trees change together. No seam between room ground and land.
- Dawn, dusk, night, rain, caves and interiors look as before.
- Classic atmosphere, Mobile and OpenGL stay readable.
- The user picks from the pictures before anything lands.

## Validation

Capture rooms: 117078, 117089, 117097, 8778, 2432

Pictures go to the laptop first, one batch per candidate. Compare histograms as well as looks. lighting_smoke and graphics_settings_smoke.

## Decisions and evidence

- Estimated only, by a model of the tone curve: sun x2.5 with fill x1.25 takes sunlit grass from 113 to 156 and white walls from 172 to 206.
- Contact shadows (SSAO) are not the cause of the black shade: on and off differ by 0.72, two equal runs by 0.74.
- FEAT.609 and FEAT.625 set the present values. Read their decisions before changing one.

## Handoff / resume

Updated: 2026-12-21, Europe/Berlin
Commit: none
Implemented: nothing
Next action: see the acceptance
Blockers / unverified: none

## Haze belongs to the choice, 2026-12-22

The user, 2026-12-22, relayed by the session Shader: "I have the feeling we lost quite some quality of the terrain that we previously had. Many terrains look rather weak and bleak." Comparison of one Shire farm (1882, 2226), 24 November against 21 December: <storage>/topics/shaders-1221/terrain/farm-nov24-vs-dec21.jpg (different cameras). Since FEAT.609 (13 December) the Enhanced atmosphere veils the distance: 32 % by day on open land from 32 to 280 units past the eye's distance, 45 % inside instances from 24 to 210. AgX with white 4.5 came the same day, its share is not isolated. ADR 0114: the atmosphere never costs the user the map. The trial on feat/daylight-712 @ 0ab9e5d94c has six candidates, two of them without haze, and the farm 1882 as sixth place. Shipped values unchanged. The land's late detail is FIX.1415.

## Handover 2026-12-22

The user chose "Half" on 2026-12-22 (asked in the pictures session, board 1b4ea37b9d61): sun 1.6, fill 0.90, exposure and distance haze as before. Built on feat/daylight-half-712 @ 94bb0e09f2, WIP: nothing has run on it yet. Next: lighting_smoke, graphics_settings_smoke, review, hand over for the package after the bake. feat/daylight-712 is only the trial tool and does not land. Context: docs/plan/bree-finish.md, Handover.

## Independent review 2026-12-22 · d3cf1ab49b · Daylight review 2026-12-22

- reviewer: Daylight review 2026-12-22
- model: opus
- day: 2026-12-22
- sha: d3cf1ab49b
- verdict: land
- check: lighting_smoke
- remaining: Not looked at after the fix: dusk ramp, cloud at noon, prop shadows on rock while crossing a mouth.
- source: <storage>/topics/light712/review-half.md
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Independent review 2026-12-22 · 65604dfe61 · Daylight review 2026-12-22

- reviewer: Daylight review 2026-12-22
- model: opus
- day: 2026-12-22
- sha: 65604dfe61
- verdict: land
- check: lighting_smoke
- remaining: Not looked at after the fix: dusk ramp, cloud at noon, prop shadows on rock while crossing a mouth.
- source: <storage>/topics/light712/review-half.md; last look: test-only change, equivalent
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
