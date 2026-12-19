---
id: "FEAT.674"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.674 — Weather effects: replace the Kenney particle textures (rain, snow, lightning) and improve the weather look
## Goal and scope

Request: the user, 2026-12-19, on the list of remaining Kenney and Quaternius assets (after FEAT.399 Step B), point 4
"Weather & item icons": "Add a ticket for 4 - to improve the particle textures and weather effects".

Outcome: the weather looks of our own instead of Kenney's: `src/runtime/.../weather_view.gd` draws rain, snow and lightning with
four Kenney particle textures (`assets/weather`, git, FEAT.399 point 12). New particle textures in the house look (muted,
Tolkien-like, ADR on readability over atmosphere) and better weather effects: rain streaks and splashes, snowfall, lightning
bolts and flashes, sized and paced to the camera, readable and never covering the room (readability rule). The Quaternius item
icons named in the same point (item_classifier.gd, categories.json, character_effects.gd, ground_items_view.gd) are part of
FEAT.399's inventory; replacing them is out of this ticket unless the user adds them.

Depends on: FEAT.399 (Kenney/Quaternius inventory); FEAT.571 (room ambient effects player) for shared particle code.
Constraints: no addons in what ships (ADR 0220); muted look; nothing darkens or occludes the view.

## Acceptance

- weather_view.gd uses no Kenney texture; assets/weather holds our own textures with provenance.
- Rain, snow and lightning read clearly in off-screen pictures at day and night, on the Laptop preset too.

## Validation

Off-screen pictures of rain, snow and a storm in an open room for the user; a perf check on the laptop preset.

## Decisions and evidence

- 2026-12-19, the user (quoted above).

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: none
Implemented: ticket only.
Validation: none.
Next action: picture study of the current weather and a texture batch.
Blockers / unverified: none
