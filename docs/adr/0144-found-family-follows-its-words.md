# 0144 — A found place's family follows its words: dens, graves, perches and patches are no houses
Status: accepted
Date: 2026-11-26   Decided by: Fable (batch D plan, decision 6; the user away)
Tags: spaces, rooms, land   Tickets: FIX.664, FEAT.216

## The user's words
> Not recorded. Fable's batch D plan of 2026-11-26 (decision 6, job D5) carries it: "natural shelters (stump, tree trunk, den,
> hollow, nest, under the wagon) -> new family `den` (in place, natural floor, no kit walls, no house model); barrows/tombs/graves ->
> `cave`; tree houses -> `perch`; gardens -> `patch`; hobbit-holes, barns, cabins stay `house`."

## Context
The found rule for small roofed places (S-7, `house`) gave the family `house` to everything it took: a Rotting Stump, Inside the Tree
Trunk, a Mossy Den, Under the Wagon, barrows and tombs, tree houses. The family (FEAT.83) decides how the place is built: a built floor
(PlaceFloor.BUILT_FAMILIES), dressed steps on its slopes (RoomWays.BUILT_SPACES), the house census and its models.

## Decision
- One function, `FoundFamily.read()` (tools/found_gd/rooms/found_family.gd), reads the place's name, then its own rooms' names, and says
  what the words make it: `den` (a stump, a trunk or hollow, a den, lair, nest or burrow, the inside of a tree, under the wagon),
  `cave` (a barrow, tomb, grave, crypt, cairn, burial mound), `perch` (a tree house, a flet, the branches, a tree-top) or `patch`
  (a garden, orchard or yard). A building word in any of the names (a hobbit-hole, a barn, a cabin, a hut, a cottage, a cellar, a
  bedroom, a temple ...) keeps it a house. Room descriptions are not read: they name what stands around a place, not what it is.
- Only a `house` family changes (`FoundFamily.refine()`), on a new find and on a stored space alike. The place's id never changes:
  the matcher compares the refined families (FoundLayer.same_family()).
- `den` is new: its rooms are the land's own ground, with no kit wall on any side (KitFace.of()), no built floor and no dressed steps
  (it is in neither built list), and it is no building of the house census. `cave` and `patch` are drawn as those families already
  are. A `perch`'s rooms keep the up-a-tree handling the readings give them (RoomFacts) and may be laid over their foot
  (tools/readings_places.py); a perch room that handling does not take (MMapper's INDOORS) stands in place with no kit wall, as a
  den's (FoundFamily.NATURAL).

## Why
A natural shelter or a grave drawn as a house (kit walls, a paved floor, a house model offered) contradicts its own words.

## Consequences
RulesHash.RULES_VERSION rises (12): the next landing's found step rewrites found.json's families. Room descriptions stay unread for
the family; a place whose name says nothing stays what its rule says.

## Sources
The coordinator's batch D plan, 2026-11-26 (job D5, decision 6); FIX.664; tests/found_family_smoke.gd.
