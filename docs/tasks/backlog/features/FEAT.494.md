---
id: "FEAT.494"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.494 — Map split: the imported MMapper map, its pairing to our seed and the minimap reading its grid through one source (slices 1, 2, 6, 8)
## Goal and scope

The user, 2026-12-03 (exact words, the whole message in `<storage>/map-split-1203/USER-WORDS.md`): "We should internalize what we know about the map. Seed the mmapper positions we used for bake, use them internally. [...] Rest of the data becomes imported map and the user should benable to load his own mmapper map. This does not change any graphics, sides. Where this also leads, we need to improve the minimap - draw lines connecting rooms, oneway marks, draw texts as minimapper does. This includes notes and whatever additional text they have. We should also load this information and allow the user to show it per click on a button up at minimap (or bind) We should then show nites about the room in main view, or herbs or stuff like that. May be the click should offer a checkboex with available options."
Later the same day: "The map adjustment is important, but will come after all the fixes. UI and HUD changes go in parallel." On the shipped map: "For now ours, may be I'll like the other one more later".

The world stays built from our seed map; a player's own MMapper map only informs the minimap and the room's notes (DECISION.md F1-F10). Slice 1: `ImportedMap` (`src/shared/map/imported_map.gd`), the pairing to seed rooms (`src/shared/map/map_pairing.gd`, about 99.4 % of rooms), the fence (no geometry, no routes from imported data); `#loadmap`, the picker and the setting load the imported map only. Slice 2: the minimap reads its grid through `minimap_source` (cells, exits, labels, group marks, Find, room menu). Slice 6: menu rows "Load your MMapper map..." / "Use the shipped map", the body on a room only the player's map has, door names and secrets from the player's map under F6 / ADR 0162. Slice 8: live exits against the seed sent as a play update.

Study: `<storage>/map-split-1203/STUDY.md` (part D: minimap and main view). Fable's decision, owners table and slices: `<storage>/map-split-1203/DECISION.md` (sections 3-6; the ADR draft in section 8, its number reserved at slice 1's landing).

Fact and owner: new: map.imported (owner ImportedMap), room.pairing (owner map_pairing.gd:pair), minimap.cell (owner minimap_source.gd; forbid catalogue.coordinate( and catalogue.cells in minimap*.gd)

## Acceptance

- With another map loaded (redhorn-shift) the 3D world is identical; the log line gives the pairing counts.
- Pairing fixtures: a renumbered map, a map without ids, duplicate names stay unpaired.
- An imported-only secret or exit makes no geometry and no route (a rule test).
- Default map: the minimap shows no visible change after slice 2; redhorn-shift shows its own layout with the body right (a look).

## Validation

Rule tests named in the acceptance; quick_gate; a look by the user where the acceptance says so.

## Decisions and evidence

Fable decided the split (DECISION.md, recorded as Fable's); the user chose our map as the shipped one ("For now ours"). Not to do (DECISION.md section 5): a JSON seed, reading .mm2, a new protocol package, MMapper's icons, models or doors from notes, routes over imported exits, imported ids in any stored file, two sets of ticks, any bake before slice 7.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: nothing; filed from the study
Validation: none
Next action: after the stabilization goal; slice 1 first (invisible, no bake), then slice 2 with a look
Blockers / unverified: none

## Refresh 2026-12-22

Slice 2 landed on 2026-12-03 (49035f8db0, MinimapSource). Left: slices 1, 6 and 8. There is no imported_map.gd yet. ADR 0265 (our own text seed, 2026-12-05) already gives the fence between seed and import; read it before slice 1.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
