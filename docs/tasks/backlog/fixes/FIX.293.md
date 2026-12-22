---
id: "FIX.293"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.293"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.293 — Small Stone Bridge 13847: bridges flake where the deck meets the ground, and the brook the words put under a bridge is drawn
## Goal and scope

The user, 2026-10-25, at 13847 Small Stone Bridge over the Brook (Dunland, 314,-202, FIELD; exits north and south to plain, east and
west ROAD): "Bridges like 13847 flaking, because they touch the ground texture. Also this bridge in theory also has water underneath. It
is not reachable and exits lead to the bridge, but it must be there." The room's words: "divided in two by a brook ... The small brook
flows past the farmyard and under the bridge, out into a larger river to the south."

Two rules, for every bridge, not for one room:

1. The ground and a deck never share a plane. The deck's top is the room's floor (heights.json `fixed`; ObjectBridges builds its top at
   0); the banks at its ends hold that height, and so did the land of the bridge's own cell (the abutments, a cut's rims). The
   planes-and-faces stage now lets the dry land of every bridge's cell down to `DECK_CLEAR` (0.15) under the deck's top where it stood
   nearer, or up to `ABOVE_MOST` (1.0) over it (bridges_under.clear_under_decks(), last in planes_faces.write_world()); verify fails on
   any left (deck_ground_faults()) and lists land higher over a deck (a deck in a hill: the gorge rules', not dug out into a box).
2. A brook the words put under a bridge with no room of water beside it is drawn: surface_features.river_under_deck() runs a river in a
   gorge across the span (water_bake.gorge_rivers()), now also for words naming the water first (WATER_UNDER: "the small brook flows ...
   under the bridge"). Where rooms of water lie beside the deck, FIX.271's water_bake.water_links() runs the river on under it.

Owned: bake/{bridges_under,surface_features,verify}.py, tools/planes_faces.py (write_world), tests/test_bridges_under.py.

## Acceptance

- verify: "the land of every deck's cell at least 0.15 under its top" passes on the trial (no bridge listed).
- 13847: water under its deck, north to south, the deck over it (FIX.271's join of 13848 Brook by the Ridge and 13780 Forest Stream).
- 120627 Old Thickets ("a small walkway emerges, crossing over a gushing stream"): a river under its deck; no longer in NO_READING.

## Validation

`python3 -m unittest tests.test_bridges_under` (land let down off the deck, water kept, a hill kept, float16 at 300 units; the words).
The land changes with the next trial bake (packages 9, 11, 12): `--verify` and the map tier there; a look at 13847 and one stone bridge
over a cut (115363) for the step at the deck's ends (at most 0.075 outside the cell, hidden by the deck's end).

## Decisions and evidence

Census on the release bake (data/world of 2026-10-25, 68 bridge plates):

- Part 1: 67 of 68 bridges have dry land of their cell within 0.15 under the deck's top or up to 1.0 over it (with 0.06 either way: 64
  over 5% of the cell). The rule lets down 1490 points in 67 cells (13847: 33); after it, 0. Land higher over the deck stays in 9
  (8537, 12833, 13669, 15265, 112509, 113774, 118738, 119246, 119249), most of them FIX.271's gorges.
- Part 2: 26 bridges' words put water under them (SPANS_WATER 25, WATER_UNDER adds 7131 Bridge over the Bruinen). 24 have rooms of water
  beside the deck, which FIX.271 joins under it (13847 among them: 13848 north, 13780 south, both within BRIDGE_GAP; the release bake,
  made before FIX.271, had no water under it). Two have none: 8537 A Creaking Bridge (its way down off the grid, river_under_deck()
  already) and 120627 Old Thickets (its words; SPANS_WATER since FIX.271's 3c23eeadb, its NO_READING entry was stale).

The deck is not lifted in the client: the figures stand on the deck at the room's floor (GroundHeight.baked_floor()), and the land is
the bake's; the rule lives where the land is made.

## Handoff / resume

Updated: 2026-10-25
Commit: fix/bridge-brook-13847 (based on fix/lhun-river-sea: FIX.271's bridge water rules are not on main yet)
Implemented: both rules and their check; tests.
Validation: unit tests pass; no bake or Godot run (the machine busy with the trial).
Next action: ride the next trial bake; read verify's deck line and the note of land over decks.
Blockers / unverified: the land on a bake; the Godot smokes over bridges (under_bridge_smoke, bridge_arch_smoke, props_smoke) on it.
Proposed TODO / changelog text: Bridges no longer flicker against the ground: the land under every deck stands off its plane; a brook
the words put under a bridge is drawn there.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
