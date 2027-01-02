---
id: "FEAT.949"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
verification: {"scenario": "Switch lantern warmth live and after restart, preserve torch, gem, staff, static lights and discovery", "visual": "Natural at 15 percent in the same seven views"}
topic_plan: "self"
fast_check: "Settings round trip, missing and invalid default, source palette and linear luminance tests"
deep_check: "Settings UI change and reload, dynamic source changes, repeat seven underground views on landed main"
stage: "handed-over"
branch: "feat/lantern-warmth-0102"
worktree: "mume3d-ered-warmth0102"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-ered-warmth0102", "branch": "feat/lantern-warmth-0102", "started": "2027-01-02T01:12:00Z"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
review: {"reviewer": "warmth_review", "model": "Codex", "day": "2027-01-02", "sha": "bce5358dfc49", "verdict": "land", "check": ["graphics_settings_smoke", "carried_light_smoke"], "remaining": "Seven matching captures on landed main", "source": "storage/ered1228/light0102/production-review.md", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
---

# FEAT.949 — Lantern warmth in Graphics settings, Natural at 15% by default
## Goal and scope

User, 2027-01-02: “Looks good, implement the setting with 15% as default. Keep the different light sources distinct. Sync with the executor and Moria session, show me the same screenshots again once it lands.”
Clarification: “Natural at 15% warmth, with a little amber left”.

Expose Lantern warmth in Graphics for the player's ordinary lantern in live play and trials.
Fact and owner: room.light, src/runtime/render/map_lighting.gd:lantern_need. Keep all need and visibility rules intact.

## Acceptance

- Neutral 0%, Natural 15% (default), Warm 50%, Classic 100%. Classic matches the previous lantern.
- Live changes persist across restart. Missing or invalid values select Natural.
- Mix in linear RGB at equal luminance. Preserve reach, energy, shadows, torch, staff, gem and environmental colours. No material or bake changes.

## Validation

Capture rooms: 97325 1 36 37246 34285 37521

Run graphics_settings_smoke, carried_light_smoke and lighting_smoke. Repeat the seven Blue Mountains and Moria views after landing, including both directions in 37521. Compare wood, stone and other lights to the original and neutral controls.

## Decisions and evidence

ADR 0623. The neutral control reduced the amber wash but made timber look grey.

## Handoff / resume

House Kit implementation with independent reviews. Send the gate to the coordinator and return matching screenshots to the user.

## Independent review 2027-01-02 · 23973eee278a · warmth_review

- reviewer: warmth_review
- model: Codex
- day: 2027-01-02
- sha: 23973eee278a
- verdict: land
- check: graphics_settings_smoke, carried_light_smoke
- remaining: Seven matching captures on landed main
- source: storage/ered1228/light0102/production-review.md
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Independent review 2027-01-02 · bce5358dfc49 · warmth_review

- reviewer: warmth_review
- model: Codex
- day: 2027-01-02
- sha: bce5358dfc49
- verdict: land
- check: graphics_settings_smoke, carried_light_smoke
- remaining: Seven matching captures on landed main
- source: storage/ered1228/light0102/production-review.md
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276
