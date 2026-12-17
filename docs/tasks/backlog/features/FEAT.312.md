---
id: "FEAT.312"
kind: "feature"
status: "parked"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.312 — A bank built in the game behind each seated entrance: modest opening, land behind it big enough, flat where the frame touches
## Goal and scope

The user, 2026-11-18: "I do not want the entrance itself to be too big. I want it to be modest, but the land behind it to be big enough.
Which would not be too huge." And on the standing complaint (nothing behind the entrance, the frame does not touch the rock, the backing
could be higher and flatter where they meet): "Just force and raise the rock where needed for the entrance?"

For every way in that is seated in real land (mouth_seats.json `seats`; 154 on 2026-11-18: 111 framed, 43 bare openings) the game builds
a bank behind and round the opening, per entrance, from numbers (no model file), on top of the land sheet and without changing it, so no
land rule (E12 others' stand areas and walks, E21 the rim, the 2-unit grid, half-float storage) can thin it:

- Sized from the opening, never the other way round: over the opening's top a cover of about a third of its height; a shoulder on each
  side of about half its width, falling to the ground round it; a few units deep, so no daylight or drop shows behind it from the side.
  For a 5 wide, 2.4 clear opening about 10 wide and 3 to 4 high.
- Upright and flat where the frame or the dark panel touches it; rounded everywhere else; its foot follows the drawn land under it.
- Wears the ground of its surroundings (grass, earth, scree), rock only round the hole: a bank with a cave in it, not a boulder.
- Built only for what the land falls short of (the set-in reading, bake/mouth_setin.py and tools/entrance_report.py's census: back not
  in rock, thin, sides open, bare opening without cover); a well seated entrance is left as it is.
- Stays off the neighbours' kept-clear strips and walks (room_exits.gd); there it may be narrower on one side.
- Ways with no seat on flat land (89) keep the generated rock formation with its dark hole (CaveMouth.build_knob(), FREE_FRAMES). The
  user: "It becomes recognisable by players, they know what to expect."
- One hand file (data/props/, a row per `room:side`) overrules the automatic result: height, width, depth, lean left or right, ground or
  rock surface, off, or the rock formation instead. Rows not listed follow the rule.

Not in scope: overhangs in the land itself, finer land points locally or everywhere (weighed 2026-11-18: one height per point never
folds over; four times the points for half the spacing in file, bake time, memory and triangles, and the land rules still hold).

Owned: src/runtime/rooms/cave_mouth.gd, mouth_frame.gd, a new builder beside them, the hand file, its tests. No bake change expected.

## Acceptance

- At 2718 (MAPEDIT.887), 11011 south (MAPEDIT.892) and 120965 (FIX.531) the frame or opening touches a flat upright face, nothing open
  shows behind or above it, and the opening has cover from above.
- No bank is wider than twice its opening or higher than its opening plus half, unless the hand file says so.
- A hand row changes one entrance and nothing else; no bake is needed for it.
- The census gains a line for built banks and reports 0 seated entrances with the back not in rock or a side open after the bank.

## Validation

Unit tests for the sizing and for back closed, sides closed, flat face; the mouth smokes against the baked world; quick gate. The seam
against the real land and the look are judged by the user in the game after landing (no preview bakes, no captures from the session).

## Decisions and evidence

- Mesh over land: chosen because the land rules are what thin the backing today (FIX.548, fix/mouth-hollow m1118k, fix/entrance-rest).
- Related: FEAT.305 (small hill in the bake, switched off), FIX.551 (hill-named caves on flat land), FIX.531 (cover for bare openings),
  FIX.555, MAPEDIT.887, MAPEDIT.892, MAPEDIT.606, MAPEDIT.980.
- Estimate given to the user: about half a day for a first version, one round of the user looking, a few hours for a second pass.
- Known risk: a visible seam where the bank meets the land; water mouths and mouths between two rooms come out narrower.

## Handoff / resume

Updated: 2026-11-18 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: wait for the user's word (budget and time), then the first version
Blockers / unverified: parked by the user until there is budget and time
