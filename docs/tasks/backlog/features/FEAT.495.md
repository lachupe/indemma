---
id: "FEAT.495"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.495 — Richer minimap: lines, one-way arrowheads, MMapper text/line/arrow marks, the Map info layers, button, ticks and N (slices 3-4)
## Goal and scope

The user, 2026-12-03 (exact words, the whole message in `<storage>/map-split-1203/USER-WORDS.md`): "We should internalize what we know about the map. Seed the mmapper positions we used for bake, use them internally. [...] Rest of the data becomes imported map and the user should benable to load his own mmapper map. This does not change any graphics, sides. Where this also leads, we need to improve the minimap - draw lines connecting rooms, oneway marks, draw texts as minimapper does. This includes notes and whatever additional text they have. We should also load this information and allow the user to show it per click on a button up at minimap (or bind) We should then show nites about the room in main view, or herbs or stuff like that. May be the click should offer a checkboex with available options."
Later the same day: "The map adjustment is important, but will come after all the fixes. UI and HUD changes go in parallel." On the shipped map: "For now ours, may be I'll like the other one more later".

Slice 3: lines between rooms that are not a plain neighbour step, a single arrowhead at the far end for one-way (adjacent one-ways keep the in-room triangle), MMapper's text / line / arrow marks (read pos2 and the angle), thinned by zoom and gated by Discovery. Slice 4: the Map info layers (notes, herbs, the other text classes, mob and load flags, hidden door names, exit kinds as dotted walls, dark / no-ride / no-sundeath), a button on the minimap's top edge and in the large map's frame, a tick list of only the kinds the loaded map has with counts, `N` / `#mapinfo KIND on|off`, two remembered sets (corner and large), kept over a restart. Hover on the large map shows a room's note, flags and texts. Our own line glyphs, never MMapper's icons (F10). Design: DECISION.md section 4.1-4.2 and 4.4.

Study: `<storage>/map-split-1203/STUDY.md` (part D: minimap and main view). Fable's decision, owners table and slices: `<storage>/map-split-1203/DECISION.md` (sections 3-6; the ADR draft in section 8, its number reserved at slice 1's landing).

Fact and owner: minimap.cell (FEAT.494); room.map_info (owner src/shared/map/map_info.gd:of) for what the layers show

## Acceptance

- Default map: the Dunland seam, a loop and a river's name drawn (the first visible change; a look).
- Each tick draws and clears; the ticks survive a restart.
- Only kinds present in the loaded map are listed.

## Validation

Rule tests named in the acceptance; quick_gate; a look by the user where the acceptance says so.

## Decisions and evidence

Fable decided the split (DECISION.md, recorded as Fable's); the user chose our map as the shipped one ("For now ours"). Not to do (DECISION.md section 5): a JSON seed, reading .mm2, a new protocol package, MMapper's icons, models or doors from notes, routes over imported exits, imported ids in any stored file, two sets of ticks, any bake before slice 7.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: nothing; filed from the study
Validation: none
Next action: after FEAT.494 slice 2
Blockers / unverified: none

## Refresh 2026-12-22

Slice 3 landed on 2026-12-03 (680529e802): lines, one-way arrowheads, the mapper's marks. FEAT.494 slice 2 (one source for the minimap's grid) is on main too, so nothing blocks slice 4: the layers, the button and the ticks.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
