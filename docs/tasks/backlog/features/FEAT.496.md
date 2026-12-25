---
id: "FEAT.496"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.496 — Map info in the main view: the room card's Note and flags line and floating 3D tags for herbs, notes, treasure, deathtraps (slice 5)
## Goal and scope

The user, 2026-12-03 (exact words, the whole message in `<storage>/map-split-1203/USER-WORDS.md`): "We should internalize what we know about the map. Seed the mmapper positions we used for bake, use them internally. [...] Rest of the data becomes imported map and the user should benable to load his own mmapper map. This does not change any graphics, sides. Where this also leads, we need to improve the minimap - draw lines connecting rooms, oneway marks, draw texts as minimapper does. This includes notes and whatever additional text they have. We should also load this information and allow the user to show it per click on a button up at minimap (or bind) We should then show nites about the room in main view, or herbs or stuff like that. May be the click should offer a checkboex with available options."
Later the same day: "The map adjustment is important, but will come after all the fixes. UI and HUD changes go in parallel." On the shipped map: "For now ours, may be I'll like the other one more later".

Slice 5: `MapInfo` as the one reader of notes, herbs, flags and marks. The room card gains a Note line under the doors line ("+more" into Details) and the information flags in its flags line when Map info is on; the dossier's Note, flag and mark sections read the same MapInfo. Floating 3D tags for the body's room and the rooms beside it, in the place labels' style: herb leaf and name, a note's first line, treasure, key, deathtrap; shown when "In the main view" is ticked, hidden in a fight. Labels, not models: no herb models, props or doors from a note or a player's flag. Design: DECISION.md section 4.3.

Study: `<storage>/map-split-1203/STUDY.md` (part D: minimap and main view). Fable's decision, owners table and slices: `<storage>/map-split-1203/DECISION.md` (sections 3-6; the ADR draft in section 8, its number reserved at slice 1's landing).

Fact and owner: room.map_info (owner src/shared/map/map_info.gd:of; forbid reads of the note field elsewhere; known copies room_dossier.gd, room_props.gd:496 removed here)

## Acceptance

- Card and tags follow the ticks; the forbid row for `note` reaches 0.
- The first visible change in the 3D view: a look by the user.

## Validation

Rule tests named in the acceptance; quick_gate; a look by the user where the acceptance says so.

## Decisions and evidence

Fable decided the split (DECISION.md, recorded as Fable's); the user chose our map as the shipped one ("For now ours"). Not to do (DECISION.md section 5): a JSON seed, reading .mm2, a new protocol package, MMapper's icons, models or doors from notes, routes over imported exits, imported ids in any stored file, two sets of ticks, any bake before slice 7.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: nothing; filed from the study
Validation: none
Next action: after FEAT.495
Blockers / unverified: none

## Dependency taken from this record's own text, whole ticket (2026-12-25)

Depends on: FEAT.495

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
