---
id: "FIX.1414"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Bushes and hedges in room 117063 are a muted green close to the trees, twigs brown, shapes unchanged"}
topic_plan: "self"
fast_check: "cover_plan_smoke checks that drawn leaves carry only neutral tones and the material the colour"
deep_check: "graphics_settings_smoke, barrier_preload_smoke, gpu_readback_smoke and meshy_looks_smoke build the plants on each preset"
landed: "0fd216aff321 2026-12-22"
landed_work: "0fd216aff321"
implementers: ["Vegetation", "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["cover_plan_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "0fd216aff321 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1414 — Bushes and hedges draw bright lime beside near-black trees: the drawn leaves carry a saturated green the room's muting never reaches
## Goal and scope

Request: Graphics, 2026-12-22, board 3cd738c7d80c, room 117063 on the laptop: "The bushes and hedges are bright lime with large flat facets, the trees beside them almost black".
Outcome: bushes, hedges, thickets and grass tufts drawn in code take their colour from their material, so each room mutes them like every other plant.
Out of scope: shapes, triangles and level distances (the large far leaves follow under FEAT.113); the darkness of the trees (sky light and shade, Graphics).
Depends on: nothing.
Constraints: the shader stays as it is; twigs stay brown, dry bushes straw.

Fact and owner: the leaf colour, `src/runtime/rooms/field_foliage.gd:leaf_colour`.

## Acceptance

- In room 117063 on the laptop preset the bushes and hedges are a muted green close to the trees, not lime.
- Twigs are still brown, dry bushes and the tussock still straw.
- Shapes and triangle counts are the same as before on every level.

## Validation

cover_plan_smoke, graphics_settings_smoke, barrier_preload_smoke, gpu_readback_smoke, meshy_looks_smoke.
Capture rooms: 117063

## Decisions and evidence

- Cause and measurements: `<storage>/topics/vegetation-1221/lime-bushes.md`; the fix and its computed colours: `<storage>/topics/vegetation-1221/fix1414.md`.
- Computed for room 117063: leaf mean (87,101,54) before, (49,51,36) after, the same as the bush texture these plants replaced.
- The tussock has a straw colour of its own (Vegetation, 2026-12-22): the shared green would draw it much darker than its old model.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: fix/lime-bushes-1222 @ 5455abf53bc719f29e83d7bf6e7e766a651edc7b
Implemented: colour on the material, neutral tones in the vertices
Validation: gate queued (job plants-gates-1222)
Next action: gate, one picture before and after, fresh review
Blockers / unverified: nothing seen in a running game yet

## Note 2026-12-22

2026-12-22: cause and evidence in <storage>/topics/vegetation-1221/lime-bushes.md. FieldFoliage puts bright greens in vertex colours on a white material (field_foliage.gd:21-24, 103-109); palette.gdshaderinc:414-419 multiplies vertex colour in after the desaturation. On every preset. Direction: one leaf colour on the material, vertex colours only light and dark. Far leaves (24 flat leaves from about 6 m on the laptop) are a second step after FIX.1395 lands. Picture: <storage>/topics/aa706/laptop-mobile/bree-day-10-off.png, room 117063.

## Note 2026-12-22

Capture rooms: 117063

## Note 2026-12-22

2026-12-22: fresh review on 5455abf53b: FIX FIRST. Thicket sides (side_draw.gd leaves()) are drawn at saturation 1.0, so the brown twigs would turn green there (<storage>/topics/vegetation-1221/review-fix1414.md). Gate stopped, correction under way.

## Note 2026-12-22

2026-12-22: corrected at 0fd216aff3: side thickets take the side trees' muting (side_draw.gd leaves()); gate lime-gate-1414 queued behind the oak's, second review running.

## Note 2026-12-22

2026-12-22: second review on 0fd216aff3: LAND after pictures and a green gate. Left as low: side tussock still unmuted (side_draw.gd:1120), surround grass at 0.45. Pictures of 117063 and 8778 about 09:00.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: cover_plan_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
