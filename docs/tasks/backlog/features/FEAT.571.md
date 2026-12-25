---
id: "FEAT.571"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.571 — Ambient visual effects in rooms from the readings: a room effects table and its player (drips, mist, smoke, dust, leaves, light shafts, torch flicker, glow)
## Goal and scope

The user, 2026-12-08: "Focus also on possible sounds, effects, visual effects we could add." and, on what to collect:
"what is happening in the rooms, or may be happening because of the surroundings." Split from FEAT.563 step 4a.

The group reading gr-1 names visual effects per room, each with a quote and whether the room's words state it or the
surroundings imply it. Rooms with at least one non-sound effect row: 2,398. Rooms by kind: wind 899 (of the rows 540
inferred), creatures 363, water motion 355, particles 334, light 250, mist 179, fire 100, smoke 62. By subject (words in
the effect rows): falling leaves 160 rooms, mist and fog 154, torch and candle flicker 132, dust 127, light shafts 98,
glow (fungi, embers, lichen) 58, smoke 54, drips 51, spray 49, snow or rain 29, sparks 15.

What to build, like the room sounds (FEAT.531; tools/readings_sound.py is the model):
1. **A room effects table**: one writer (a tool beside readings_sound.py) reads data/world/readings/groups and writes
   data/vfx/room_effects.json.gz: room key -> effect ids with a strength (stated here = full, inferred or next = faint),
   and the instance profile's `bed` rows applied to every room of the instance. A word map from the rows' words to a
   small catalogue of effect ids; a facts.json row for the table.
2. **A catalogue of about ten effects**, each one small particle or shader effect with a draw budget: drips, spray,
   mist, smoke, sparks, dust motes, falling leaves, fireflies, torch flicker, light shafts, glow.
3. **A player** in the client that shows the current room's effects (and faintly the neighbours' where the row says
   `next`), fades on room change, and obeys a settings switch and the draw budget on Mobile and Compatibility.

Not in scope: weather over the whole sky; critters (FEAT.572); effects of spells and fights (FEAT.520 and after).

Price, stated before anything is built: no reading cost (gr-1 is paid). About two worker-days: half a day for the table
and word map, one day for the catalogue and player, half a day for budgets and the three renderers; no bake (the table is
read at run time); one look by the user at five places (a cave, a waterfall, a forge, an autumn wood, a misty marsh).

## Acceptance

- The table is made by one tool from the stored reading, with a test, and holds only catalogue ids.
- In a room whose words state an effect, the effect is seen; an instance's bed is seen in all its rooms.
- Effects cost no more than the stated draw budget on each renderer and can be switched off.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
