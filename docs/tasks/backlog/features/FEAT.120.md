---
id: "FEAT.120"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "FEAT.120"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.120 — The Great Causeway of the Road of the Smiths as a dwarven viaduct: span models (straight, corner, ruined) on black-marble columns, sixty feet up
## Request

The user, 2026-10-27, after MAPEDIT.105 (the hut by Reeds 12118 gone, the causeway one stone L): "Is causeway bridge actually made of
stone? If we need more bridge models - add ticket for the meshy generation list".

## What the words say and what is drawn

Stone, in every room of it: On the Great Causeway 12133 "a monumental structure of stone, a great causeway elevated upon columns of black
marble and carrying an ancient highway over the floodplains of the Glanduin and Forglanduin. Built by the dwarves five thousand years ago
... battered but strong"; The Great Causeway 12139 "Sixty feet above the mud flats of the Forglanduin the great old dwarven road marches on
columns of stone"; Ruined Bridge on the Causeway 12138 "great piers carry the ancient Road of the Smiths over the main channel ... The stone
columns have largely collapsed on the north side of the pavement; although the great slabs upholding the pavement have not collapsed, they
are tilted dangerously at crazy angles. A great mound of heavy debris - willow trunks, great roots, and mud - has been piled against and
under the span"; On the Great Causeway 12132 "The great elevated structure marches north and south, following the River Glanduin curve for
curve". Under it (95760, 95762, 99350): "a dark, moist corridor of columns", "Great stone columns rise around you, fifty feet or more in
height", "the outside of the columns ... covered with a thin blanket of moss".

Drawn now (readings.json bridge:stone / bridge_cross:stone, ObjectBridges.build_stone_deck()): the generic stone deck every stone bridge
gets, flagstones with a low parapet and stubby posts, at about the land's height; no columns, no height, the ruined span like the others.
The words want a viaduct: a deck high over the marsh on tall columns, with a corridor of columns under it.

## To do

1. Models (Tripo preferred for a kit like this, else Meshy; the user's yes on list and price first, no credits spent before): a small
   dwarven viaduct kit sized for one cell per piece (a cell's span, columns at its ends), the briefs in data/things/prop/:
   - dwarven-causeway-span: a straight span, a cell long, the paved road on top with a low parapet, carried on two pairs of tall
     columns of black marble (sixty feet), dwarven work, square and massive, worn and battered, moss low on the columns;
   - dwarven-causeway-corner: the same where the road turns a right angle (12133, west to south), one corner column;
   - dwarven-causeway-ruined-span: the span with its north columns collapsed and its slabs tilted at crazy angles, a mound of willow
     trunks, roots and mud piled against and under it (12138);
   muted: dark grey-black marble, grey paving, dull green moss, brown mud; Second Age dwarven (Khazad-dum's trade road to Ost-in-Edhil),
   about five thousand years old, battered but standing.
2. Drawing: the causeway rooms (12132, 12133, 12138, 12139; the Great Causeway's road rooms beside them where the words say causeway)
   draw the kit's piece for their way (straight, corner, ruined), the deck raised to the words' height in the bake (heights serve play: a
   high deck the camera keeps in view), and the rooms under it (MAPEDIT.105's 95760, 95761, 95762, 99350) at the marsh's level among the
   columns.
3. Other stone bridges keep build_stone_deck() unless their own words ask for more; count the stone bridges that name columns, piers or
   arches before widening.

## Goal and scope

The Road of the Smiths' Great Causeway reads as the dwarven viaduct its words describe. Owned: data/things/prop/dwarven-causeway-*.json,
the kit's assets when made, ObjectBridges' choice of piece for these rooms, the deck height (a bake change: release bake after).

## Acceptance

- At 12133 and 12139 in play: a high stone deck on tall dark columns over the marsh; at 12138 the ruined span with its debris mound.
- Under it (95760): columns round the room, the deck high overhead, no roof of a building.
- No new arrows or overlaps; MAPEDIT.105's ways keep meeting.

## Validation

Captures before/after at 12133, 12138, 95760 (play and wide); a trial bake whose verify passes; quick gate.

## Decisions and evidence

- 2026-11-15, the user: "do the feat 120"; "while doing so improve the pathway below the bridge!"; asked whether the causeway shows a double bridge.
- The installed corner (ks2_dwarven_causeway_corner) does not fit the grid: its arms run 4.35 m off the cell's middle and would reach
  4 m into 12138 and 12132. Decided by Fable, 2026-11-15: 12133 is the built stone L (bridge:stone, the turn of its two ways), the
  straight rooms 12132, 12138, 12139 draw the span model as their deck (bridges.json `model`); the corner stays installed for FEAT.255,
  whose row in docs/model-requests.md carries the grid-fit need (arms through the middle, 8 m reach, 7.3 m deck).
- 12138 draws the whole span until prop:dwarven-causeway-ruined-span is made (row in docs/model-requests.md).
- One deck a room for any map: DeckShape.one_deck() in MapProps (a second deck is left out with its fate), tests/deck_one_owner_smoke.gd,
  and tests/test_bridge_one_owner.py counts rooms listing two decks in the overlays (0).
- The way under the decks (95762 east to 95761, east to 95760, south to 99350) is a worn trail (readings.json `trodden`, a new hand key:
  per side the style of a track on a way the map gives no road), through the gaps of the spans' column pairs.

## Handoff / resume

Briefs written 2026-10-27 (data/things/prop/dwarven-causeway-span.json, -corner.json, -ruined-span.json); nothing generated.

Model request: `prop:dwarven-causeway-ruined-span` (new, P3) in docs/model-requests.md (2026-11-15)

## Preview 2026-11-15

Captures: arch:~/mume/storage/causeway-2026-11-15/ (before/, after/).

- Corner L and spans: right.
- Under 95761 at eye level, one tall rock spike and a mound still stand between the column pairs (u95761-eyes.png), so the way under is only partly cleared.
- Follow-up: find what draws that spike (cliff/drop rock or a land mound) and clear it.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 12132: a plain low grey stone bridge on short piers, not a dwarven viaduct on black-marble columns sixty feet up; the span models are not made yet.

Look at: 12132-up

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/FEAT.120/12132-play-north.png
- <storage>/ticket-shots/2026-11-15-0955b/FEAT.120/12132-play-south.png
- <storage>/ticket-shots/2026-11-15-0955b/FEAT.120/12132-up.png
- <storage>/ticket-shots/2026-11-15-0955b/FEAT.120/12132-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/FEAT.120/12132-close.png

Pipeline 2026-12-01 (ticket cleanup): branch feat/120-causeway gone (2026-12-01); back to the open pool.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
