---
id: "FIX.74"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.74"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1916-1937"
closed: "2026-11-02"
---

# FIX.74 The White Ship at the Grey Havens is drawn as rooms, not a ship

## Current triage

White Ship model/room design remains partially implemented; retain current model acceptance.

Evidence: ["TODO.md:1916 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1916–1937

- **FIX.74 The White Ship at the Grey Havens is drawn as rooms, not a ship** (F M · U M · I M · C M) *the user,
  2026-10-04, screenshot at Grand Quay (#1655)*: "The rooms to the west of 1707 is actually a Ship. Make it an instance
  and replace by some middle age wooden ship. Possibly elven ship." The ship's rooms: midships Upon the White Ship
  (1708, "the great mainmast of white timber"), The Foredeck (1841), The Aftdeck (1840) and Below Decks (95615, down
  from the aftdeck), moored west of At the End of the Pier (1707). The same ship lands at Avallone in Valinor (1814,
  1842, 1843, 95624, south of the Lamplit Quays 1802): treat both alike. Make the four rooms one instance (a ship model
  at the pier, its decks the rooms) in data/overlays/spaces.json; draw it as a wooden sailing ship, white-timbered and
  elven where a piece allows. Owner: Map Editing (spaces, the Grey Havens). No ship model is in assets/.
  Open questions: may we download Quaternius' Pirate Kit (CC0, wooden sailing ships) or another ship pack you prefer?
  **Notes, 2026-10-04.** The Quaternius Pirate Kit is on branch pirate-kit (4396b914, res://assets/props/quaternius-pirate-kit/:
  Ship_Large 15.4 m three-master, Ship_Small boat, dock pieces). The user, after its previews: "pirate kit is so
  cartoonish, be careful using it": hull and masts at most, muted to the palette, flags and skulls hidden, no pirate
  characters, treasure, palms or bright props; checked in pictures with the user's go before it ships, and a better ship
  listed as wanted (A.1) if it still reads as a cartoon. Also a boat: Aboard a Large Fishing Boat (1725, Grey Havens,
  27,-82, south of the Fish Quay 1724; four masts in its words), and the city has many piers and quays (FIX.73).
  **Built, unseen, 2026-10-04** (ShipModel, `icon: ship`): the three moorings are instances (ship:hand:white-ship-havens,
  ship:hand:white-ship-valinor, ship:hand:fishing-boat; tools/place_by_hand/ships.json) drawn outside with the kit's
  hull, masts and sails only (flags, skulls, red trim and cannons cut out by their atlas colours), in plain colours:
  pale timber and white sails for the White Ship, weathered brown and canvas for the boat. Not to land before the look.
  Open questions: does the muted Ship_Large read as the elven White Ship, and Ship_Small as the fishing boat, in your
  pictures, or should a better ship be listed as wanted (A.1)? Avallone (patch:mume:6007578) is entered from the ship,
  so it now nests in the Havens' ship instance instead of the Havens: fine?

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (the FIX.74 commit)
State found: the three moorings are ship instances drawn outside by ShipModel (Pirate Kit hull, masts and sails,
muted), the White Ship's decks one line north-south across the pier's end (0528f7ba9, the user's word of 2026-10-08),
nothing of Avallone drawn from the deck. Seen in the 2026-10-08 pictures and again off screen tonight: the hull lay
centred in its footprint, 5.39 units of open water off the end of the pier at the Grey Havens (and off the Lamplit
Quays at Avallone), its gangway reaching nothing (/home/aza/mume/captures-2026-10-08/havens/SHIPLINE-1707-after.png).
Cause: ShipModel.pieces() centred the hull on the footprint both ways.
Implemented: the hull lies alongside its anchor's quay or pier: its side ShipModel.ALONGSIDE (0.4, a fender) off the
footprint's front (-Z, towards the anchor), ShipModel.alongside_z(); centred as before where its beam fills the
footprint (the fishing boat, 8 deep: 0.2 off).
Validation: tests/ship_moorings_smoke.gd: each ship's hull, all its parts, within ALONGSIDE of the footprint's front;
red before (5.39 off at the Havens and Avallone), green after. Off screen (xvfb, 2026-10-15):
/home/aza/mume/storage/captures-2026-10-15-waters/FIX74-1707-after.png, the White Ship against the jetty's end.
Rooms to look at: At the End of the Pier (1707) and Upon the White Ship (1708) at the Grey Havens; the Lamplit Quays
(1802) at Avallone; the Fish Quay (1724) and the fishing boat (1725).
Still open, the user's: whether the muted Ship_Large reads as the elven White Ship and Ship_Small as the fishing boat
(the 2026-10-04 question), or a better ship goes on the wanted list (A.1). The decks inside are square cells (FIX.77).
Seen in passing, not chased: dark strips along the stone jetty 1707's north and south edges in the same picture.
Proposed TODO / changelog text: FIX.74: a moored ship lies alongside its quay or pier (0.4 off it), not centred in its
footprint with five units of water between the gangway and the pier.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
