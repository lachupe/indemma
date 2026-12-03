---
id: "FEAT.497"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "coordinator (with Cities)"
---

# FEAT.497 — The Redhorn shift port: move the seed by the transform tool, one package with a bake (slice 7, after nazgum)
## Goal and scope

The user, 2026-12-03 (exact words, the whole message in `<storage>/map-split-1203/USER-WORDS.md`): "We should internalize what we know about the map. Seed the mmapper positions we used for bake, use them internally. [...] Rest of the data becomes imported map and the user should benable to load his own mmapper map. This does not change any graphics, sides. Where this also leads, we need to improve the minimap - draw lines connecting rooms, oneway marks, draw texts as minimapper does. This includes notes and whatever additional text they have. We should also load this information and allow the user to show it per click on a button up at minimap (or bind) We should then show nites about the room in main view, or herbs or stuff like that. May be the click should offer a checkboex with available options."
Later the same day: "The map adjustment is important, but will come after all the fixes. UI and HUD changes go in parallel." On the shipped map: "For now ours, may be I'll like the other one more later".

Slice 7: the shift port. The transform tool moves our seed by the Redhorn shift (the Dunland seam's exit pairs four rows apart today), hand moves held, then one package with a bake. Only after nazgum is back (the user: "he is busy and not playing at the moment, may be in 20 days") and after the fixes. Design: DECISION.md section 5 and the shift report it cites.

Study: `<storage>/map-split-1203/STUDY.md` (part D: minimap and main view). Fable's decision, owners table and slices: `<storage>/map-split-1203/DECISION.md` (sections 3-6; the ADR draft in section 8, its number reserved at slice 1's landing).

Fact and owner: room.key and the seed map (MapCatalogue); no new fact

## Acceptance

- preflight map-bound clean; hand moves hold; the seam one row apart in 3D.

## Validation

Rule tests named in the acceptance; quick_gate; a look by the user where the acceptance says so.

## Decisions and evidence

Fable decided the split (DECISION.md, recorded as Fable's); the user chose our map as the shipped one ("For now ours"). Not to do (DECISION.md section 5): a JSON seed, reading .mm2, a new protocol package, MMapper's icons, models or doors from notes, routes over imported exits, imported ids in any stored file, two sets of ticks, any bake before slice 7.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: nothing; filed from the study
Validation: none
Next action: wait for nazgum and the end of the stabilization goal
Blockers / unverified: none
