---
id: "FEAT.652"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/towns"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.652 — Castle, tower and elven kits on the house kit's mechanics: one assembly, family parts swapped
## Goal and scope

Request: the user, 2026-12-16, while the house kit (FEAT.633) was in its block lab: "Actually, while at it - we also need a castle kit,
tower kit, elven kit. May we build mechanics with this kit and only replace the models?"
Outcome: one set of kit mechanics, used by every family: the plan of a building, wall fitting with apertures, joints, storeys, roofs,
ground seats, cutaway, scaling in the outer world, one owner per side. A family (Bree timber house, castle, tower, elven) is a set of
parts plus its measurements and rules (wall depth, bay size, storey height, roof forms, trim), never its own copy of the mechanics.
The mechanics this needs beyond the timber house, proven in blocks in the lab before any family's models:
- round and polygonal plans (a round tower): wall runs on an arc or polygon, apertures on a curved wall, a conical or polygonal roof;
- thick walls with a walkable top, battlements and a parapet (castle curtain walls), a wall joining a tower, a gate through a thick wall;
- elven: the lighter post-and-beam span, other eaves and roof forms, curved members (docs/plan/city-house-implementation.md, Other
  cultural families; ADR 0174).
Depends on: FEAT.633 (the mechanics and the user's three conditions before application: scaling, combining, squeezed rooms).
Constraints: ADR 0386 (blocks first); the extension contracts of docs/plan/city-house-implementation.md; no second owner of
side.stretch_owner or roof.numbers.

Fact and owner: none new yet; the kit's assembly becomes the owner when FEAT.633 reaches stage 6.

## Acceptance

- One lab fixture per family on the same mechanics: a block castle curtain wall with a gate and a walkable top, joined to a round
  block tower with a conical roof, and a block elven house; each passes the lab's checks (closed joints at four rotations, clear
  apertures, exact coverage, scaling as one unit about its pivot in the outer world).
- Swapping a family's parts changes no placement of the mechanics: the same plan gives the same joints with another family's parts.

## Validation

tests/test_house_lab.py grows a family case per family; lab pictures debug and clean per fixture.

## Decisions and evidence

The user's question was answered yes (mume-b3, 2026-12-16): the spec already plans other families on one assembly contract; round plans
and thick walkable walls are the mechanics the timber house does not need, so they are proven in blocks first.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.633's current lab slice, add the round tower and the castle wall in blocks.
Blockers / unverified: none

## Study to use, 2027-01-02

The knowledge repository holds a study no ticket cited: indemma-knowledge studies/site-atlas-2027-01-01 (private House kit research on release 0.6.3: 3,324 records of buildings and their country, 15 fort compounds with architectural instructions, 89 settlement briefs, three dark towers with plates; index.html filters by area, family and anchor room). It shows secret links: never a source for player-facing text. Use it when a fort, tower or settlement gets its kit.
