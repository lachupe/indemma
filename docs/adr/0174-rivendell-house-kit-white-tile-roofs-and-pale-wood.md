# 0174 — Rivendell gets a house look of its own: white tile roofs, dark wood on pavilions, white stone and pale wood walls
Status: accepted, revised in part by 0530 and 0548
Date: 2026-11-29   Decided by: the user
Tags: cities, roofs, kits, culture, elven   Tickets: FEAT.407

## The user's words
> Is the house design "correct"? Is rivendell very different? Color?

> Lets redo the house kit for rivendell then, before doing the icon.

And the user's three choices, 2026-11-29: "White tile, wood on pavilions"; "Meshy, small set"; "Look first". Then: "This includes roofs,
we need an improved roof kit".

## Context
The Rivendell study in mume3d-knowledge (readings/rivendell-2026-11-29) found the inside of Rivendell drawn as a flat
walled town: plaster boxes with one lancet window each (`elven_house` kit) under the grey slate elven lids. The rooms' words want
white stone and marble with much pale wood, vines merged with the buildings, porches, balconies and terraces, "a white tile roof"
and "a darker wood roof". The grey slate with curved eaves was the user's earlier choice for all elven lands.

## Decision
- An elven place may state its roofs (`elven_roof`, OverlaySchema). Rivendell states white tile: its lids are off-white tile, and
  a lid over a pavilion, platform or balcony there is dark wood. The elven lid's shape, curve, gables and spires stay
  (shape and curve revised by [0530](0530-elven-roofs-are-steep-with-a-slight-curve.md) where the house kit plans the roof). Every other
  elven land keeps the grey slate.
- Rivendell gets a house kit of its own: white stone with pale carved wood, rounded (not church) windows, porches, balconies and
  vines, from a small Meshy set whose pictures the user approves first (FEAT.407 steps 2-3). It is chosen by a statement of the
  place, not by its name.
- The roofs are a kit of their own, not only a colour ("we need an improved roof kit"): five Meshy pieces from pictures the user
  approved (white tile span, carved gable end with its spire, square roof; dark wood pavilion span and square), and a lid is built
  from the kit of its look (MapRoof.LID_KITS: town, white_tile, dark_wood; span in the middle, ends, the square over one room),
  the drawn elven lid only where a look has no kit. Shingle roofs need 6,000-8,000 triangles: at 3,000 Meshy opens the rows
  into slats (the user asked for the higher count, 2026-11-29).
- Every lid in an elven place is elven: the lid reads its whole building and the rooms about it, not its anchor room alone
  (inner rooms of the instance have no area).
- Look first: the buildings stay where they are; fewer, larger buildings and the valley's terraces come after the user sees it.
- This comes before Rivendell's icon (goal A, ADR 0154's order unchanged: Rivendell is still the last city).

- **The great house is a white stone shell with a wooden heart** (the user, 2026-12-22, of three pictures of its court: "Go for C then"). Outside: walls,
  piers, arches, the balcony with its posts and balustrade are smooth white stone with carved leaves and vines; wood only in the window frames (honey oak), the
  struts and the underside of the eaves (dark). Inside: oak and pine panels, pale unless the room's words say dark; a room whose words name stone, marble or
  velvet keeps it. Its green is living plants on the stone (vines on posts and rails, ivy and roses on walls and arches, plant boxes), clearly more than in the
  Grey Havens (the user, 2026-12-22; 13 % against 3 % of the built rooms), no green paint. The northern part stays pavilions on raised walks with one brown stone entrance and tower. Rooms and quotes: indemma-knowledge
  `readings/rivendell-2026-12-22` (walls.md, rules R1 to R5; pictures/c-stone-outside-wood-inside.jpg). The game takes the materials and forms, not the
  picture's amount of carving.

## Why
The words of Rivendell's rooms describe an airy house of white stone and wood among gardens, not a walled town; the user judged
today's look against them.

## Consequences
Refines the elven roof choice (MapRoof.ELVEN) for one place. The Cities Icons session's Rivendell steps wait for this kit; the kit's
porch, balcony and pavilion pieces are offered to the icon.

## Sources
FEAT.407; the Rivendell study 2026-11-29; the user to the Blue Mountains session, 2026-11-29.
