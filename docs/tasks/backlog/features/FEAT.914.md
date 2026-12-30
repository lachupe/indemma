---
id: "FEAT.914"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A majestic oak in the live room contents is drawn, marked as special and remembered with room, time and branch or no branch; when the line is gone the tree is gone and its last sighting stays; an ordinary tree is not marked"}
topic_plan: "self"
fast_check: "A new smoke: room contents with the majestic oak, with and without its branch, without the tree, and with an ordinary tree line"
deep_check: "Landing gate"
track: "Bugfixing"
---

# FEAT.914 — Track the trees that come and go, first of all the majestic oak that gives mages the staff branch

## Goal and scope

Request: the user, 2026-12-30, in chat, on reviewing pushed play data that held tree lines:

> Keys are objets, trees are also kinda  dynamic, sometimes. Add a ticket to track trees. There is a special kind - majestic, which is very important. It provides mages with the branch for a staff

Asked the same day whether players should share oak sightings with each other: "no".

Outcome: trees listed among a room's objects are treated as things that can come and go. The majestic oak is its own kind: easy to
notice in the room, its sightings remembered on the player's own machine (room, time, whether the branch was on it).

Constraint: no other player learns of a sighting (the user, 2026-12-30). An examined room object is sent with its rooms and can reach
the shipped data/items/items.json (item_database.gd record_object()); for the majestic oak that way must be closed too.

## Acceptance

- A majestic oak in the live room contents is drawn, marked as special and remembered with room, time and branch or no branch.
- When its line is gone from the room, the tree is gone and its last sighting stays.
- An ordinary tree line is not marked as special.
- No oak sighting enters the outbox, an examined oak's room included.

## Validation

A new smoke over room contents: the oak with its branch, without it, no tree, an ordinary tree line, and the outbox.

## Facts found (2026-12-30, main 67464d597f)

- The line is "A tall and majestic oak tree grows here, surveying the lands about it." With the branch the next line is
  "On the tree, there is a perfect oak branch."
- data/map holds the line in three rooms: Mixed Forest (mume:14440059), At a Vantage Point (mume:5698599, with the branch) and Lush
  Fields (mume:10524508, with the branch). That is what was there when mapped, not proof that it stands there now.
- data/items/faine/miscinfo.txt line 374, old and not checked in the game: the oaks load 2 near NOC, 1 in the circle of stones in the
  NOC area, 1 in Eregion near Tall Orc, 1 in Dunland near the foresters, 1 in ABR, 1 in Emyn (it says 6 and lists 7); only 2 are up
  at one time; a branch decays a few real hours after it is taken. Line 170: the carpenter in the Blue Mountains carves the staff.
- data/items/room_objects.json files the majestic oak as a plain fixture tree; some other trees stand under stationary_mobs.
  src/runtime/session/fixed_objects.gd treats a tree as fixed, with nothing to do but Examine.

## Trees that bear something (2026-12-30)

The user on "On the sprawling, twisted tree (here): Nothing.": "This is a mob, i think, not sure". The evidence says object:
- The reply is the game's listing of what lies on a thing, as for a bench; a creature's reply is a description and a condition line.
- The client files a reply under objects only when no creature in Room.Chars answers to the word.
- data/map holds the line in 24 rooms; in 15 the next line is hawthorn berries on the tree ("On the tree, there are a few hawthorn
  berries."). So "Nothing." means picked bare.
- Against it: data/items/room_objects.json lists it under stationary_mobs, one of 29 named trees the user unticked in the review of
  2026-11-03 (FEAT.191). Not yet settled by a live look at Room.Chars.

The map shows the same shape for other trees: apples and plums ("On the tree's branches ..."), pine nuts, the perfect oak branch. One rule
can serve all: a tree in the room's objects, and what is on it now.

## Open points

- Confirm in the game that the sprawling tree is no creature, then ask the user before moving its line; check the other 28 trees the same way.

- Does the bake draw the three mapped oaks permanently? Then the tree shows when it is not there, and only a bake changes that.
- Which other tree lines come and go.
- How a sighting is shown to the player (map mark, list or message).

## Sprawling, twisted tree: left open 2026-12-30

Asked whether it is a creature or an object, the user said: "I dont remember, i think a mob, but drop it for now". Nothing is filed for it either way; do not ask again unless new evidence comes in.
