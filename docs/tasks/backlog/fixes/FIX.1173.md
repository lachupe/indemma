---
id: "FIX.1173"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Full entrance where space allows and compact fallback where constrained"}
topic_plan: "self"
fast_check: "Compare full and border-only mouth choices"
deep_check: "Walk both directions and check adjacent road clearance"
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
stage: "gate"
branch: "fix/1173-cave-entrances"
assignment: {"session": "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f", "machine": "archalpha", "started": "2026-12-16T18:00:54Z"}
---

# FIX.1173 — Give single-room, single-entry caves a full entrance when space permits
## Goal and scope

User request f49c411ede1a272a6d98cf7705202a89, install 86c4c606, 2026-12-15, Stock Road 2972

> this cave to the north needs a better entrance. Please, fix cases where there is just ONE room, one cave, one entrace. It doesn't have to use the same small entrance we created for the cases when there is little space and it has to fit in the border region of the parent room.

The picture shows a small opening north of the road. Check available ground with wayin.drawn in bake/planes/mouth_choice.py drawn_table.

## Decision (the user, 2026-12-16; ADR 0401)

Asked which entrance cave mouths on flat land should get (the small rock comes from FIX.548's flat-land rule, not from little
space; 2972's cave is three rooms: Under an Archway 2976, The Serpents' Hole 123212, The Shaft 2977), the user answered: "In case
there is a whole room free for the cave and its entrance (I mean exit leads into a whole room which is an instance etc), I would
prefer a proper hill, mountain, cliff etc. With big or small, but proper entrance instance. On the flatland options might be
limited, then place the known icon. But possibly make it bigger, like 1.5-2 times bigger, so that it is obvious, this is the cave,
this is the entrance."

Scope from it: the rule is the cell beyond the side being free in the world (the cave in its own frame), not the number of the
cave's rooms. Today 2972:north is `drawn: knob`, `unlaid: raised alone on flat land` (data/world/mouth_seats.json).

## Acceptance

- A cave mouth whose cell beyond is free in the world (the cave in its own frame) is set into raised land, a hill, rock face or
  cliff, even where the land round it is flat. Verify 2972 north from the road and at the threshold.
- Where the cell beyond is taken and the land is flat, the small closed rock stays, drawn 1.5 to 2 times its former size.
- No boxy mound alone on a plain (FIX.548); adjacent paths stay clear.

## Validation

Compare roomy and constrained sites in mouth_rule_smoke and cave_mouths_smoke. Check grounding and both travel directions.

Capture rooms: 2972

## Implementation (2026-12-16, fix/1173-cave-entrances)

- bake/planes/mouth_land.py compute(): a raising way judged alone on flat land, or a hillside way on land too low for a bare opening
  (mouth_relief.hill_first()), is laid into the hill where the cell beyond is free (taken_beyond() False) and stays `unlaid` ALONE (the
  small rock) where another room holds it. The HILLS_ON_FLAT switch is gone; the hill path is the rule.
- knoll_lift() is an oval dome now: (1 - q^2)^2, its foot half the free cell and KNOLL_SPILL either side (knoll_across()), KNOLL_LONG
  as far behind, its crown just high enough (knoll_rise()) that the walls stand full height round the pocket; broad bumps, a crag and a
  wandering foot; no level top, no straight flank (the FEAT.305 knoll's "big trapezoid blocks"). About 18 units wide and 7.8 high on
  the tests' land; a neighbour's cell rises under 0.9 (150 seeds).
- src/runtime/rooms/cave_mouth.gd: KNOB_MOST and KNOB_ROCK 1.75 times. BankMouth's rock at the water reads KNOB_MOST too and grows
  alike: the same icon.
- Review (fresh Claude reviewer, 2026-12-16, after Codex's quota ran out): LAND; its three SHOULDs fixed here (the hill fitted to the
  free cell; the stand-area test moved to a room in the diagonal cell; the dome test now fails on the old knoll).
- The user's look for the hill's way in (old hill, sinking approach, dark oval, door leaf): FEAT.650.

## Request picture

<keep>/finds/request-pictures/FIX.1173.webp
