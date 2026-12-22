---
id: "FIX.77"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.77"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1719-1737"
closed: "2026-11-02"
---

# FIX.77 Rooms aboard ships and ferries: a deck with water round it, not a paved yard on land

## Current triage

Ten hand-listed vessel decks built; missing masts/rigging/hatches, Below Decks surround, ferry river and deck outline remain.

Evidence: ["TODO.md:1719", "FIX.113"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1719–1737

- **FIX.77 Rooms aboard ships and ferries: a deck with water round it, not a paved yard on land** (F H · U H · I M · C M)
  *MAPEDIT.3, the user, 2026-10-04*: inside a ship instance (the White Ship's moorings ship:hand:white-ship-havens and
  ship:hand:white-ship-valinor, the fishing boat ship:hand:fishing-boat, FIX.74) and on ferries map-wide (rooms whose
  words or names say aboard / on board / deck / ferry / raft / barge), the rooms are drawn as their terrain says (CITY:
  paving, stone walls, house fronts) on the instance's or world's bare land. Wanted: the rooms drawn as the vessel's
  deck (planks; rails or gunwales instead of walls; the openings where the exits are; masts, rigging and hatches by
  the words: "four masts reaching up into the sky"), the decks below as a hull's inside, and the water all round
  outside: the instance's sea (InstanceSurround/SeaLevel, the ship at sea level as FIX.74 placed it) or the river for
  a ferry. Both ways: a rule for ship and ferry rooms, and the three hand ship instances as its first cases. Unseen
  until a capture or the user's look.
  **The user, 2026-10-05 (again, screenshot aboard A Large Fishing Boat #1725, ship:hand:fishing-boat, still a paved
  walled yard on bare grass):** "Add TODO to fix the ferryies everywhere." So map-wide, every ship, boat, ferry, raft and
  barge room, not only the three hand ship instances; raise it in the queue.
  **Built 2026-10-08 (branch havens), seen off screen:** vessel decks as a `waterfront` kind "vessel" for ten hand-listed rooms; history in docs/history/todo-done-2026-10.md
  Left, seen in the pictures: no masts, rigging or hatches by the words (props, later); round Below Decks the
  surround is bare land, not the sea with the hull in it (a storey with no waterfront has no sea level); the Ferry in
  the Anduin stands on reeds with no water (FIX.113); the decks are square cells, a ship's outline only from outside
  (FIX.74's model). Open questions: U, "The White Ship's decks".

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (the FIX.77 commit; the ferry is the FIX.113 commit before it)
Of the four things left on 2026-10-08:
- Below Decks' surround (fixed). Cause: SeaLevel.sea_level() is per storey and counts only open water and waterfronts
  under the open sky; the ship's lower storey holds Below Decks alone (indoors), so its level was NAN and
  InstanceSurround seeded no sea (gather_some() seeds only from rooms under the open sky): the frame's bare land. Now
  a ship space's storey with no sea of its own takes the nearest storey over it that has one (the deck's,
  SeaLevel.SHIP_STOREYS up), and InstanceSurround seeds the sea right round every room of a ship space that is not
  under the open sky (the hull's inside lies in the sea). Measured: Below Decks (95615) NAN -> -1.20, the deck's.
- The Ferry in the Anduin (fixed in FIX.113): on the river room's own water between its banks.
- Masts, rigging and hatches by the words (open, not this package's): no mast, rigging or hatch prop exists in
  data/props or MapProps (the words: Aboard a Large Fishing Boat 1725 "four masts reaching up into the sky", Upon
  the White Ship 1708 "the great mainmast of white timber"; readings_props.json reads only a lamp "at the masthead").
  Needs a prop kind (a mast with yard and furled sail, a hatch) and its placement from the words: map_props /
  data/props, owned by the props workers tonight. Recommendation: one `mast` prop (the Pirate Kit's Ship_Large mast
  cut out, muted as ShipModel does) placed at the deck's middle where the words name a mast, and a `hatch` where a
  way leads down; to be done by the props owner.
- The decks are square cells, the ship's outline only from outside (open, a design choice): FIX.74's model is what
  draws the hull from outside; inside the instance each deck is a room's cell with bulwarks. A ship-shaped deck (bow
  and stern tapering over the end rooms) would be a new floor outline for vessel rooms, a look the user should choose.
Validation: tests/ship_moorings_smoke.gd: Below Decks' storey has the deck's sea (95615, 95624) and, standing there,
InstanceSurround.sea_at_world() just west of it is sea; red before (sea_y nan), green after.
Rooms to look at: Below Decks (95615) on the White Ship at the Grey Havens and (95624) at Avallone: the sea round the
hull's inside at the deck's waterline (about 1.2 under the deck) instead of bare land.
Blockers / unverified: nothing rendered. Masts and deck outline as above.
Proposed TODO / changelog text: FIX.77: Below Decks lies in the sea: a ship's lower storey takes the deck's sea level
and the instance's surround seeds the sea round the hull's inside, instead of bare land.

### 2026-10-15 the user's look (session mume-cf)

At Aboard a Large Fishing Boat (1725) the room is a square plank deck with a low rail on the sea: "1725 is not really a boat, is it? But that will probably do for now." Later: a boat's shape for the boat rooms (a hull narrowing to bow and stern, a mast and rigging), not a square deck. Priority low ("for now").

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
