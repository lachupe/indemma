---
id: "FIX.245"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
legacy_id: "FIX.245"
owner: "unassigned"
---

# FIX.245 — Props seeded from the map's frozen contents: loose objects left by players (38085's canoe) rank lowest
## Goal and scope

The user, 2026-10-17: room 38085 Deadend Tunnel draws a canoe. The map's contents for it say "A canoe has been left
here.", very likely an object a player dropped on the day the zone was mapped. "Such content should be regarded as the
least important when rendering."

93 rules in data/props/rules.json read the map's frozen `contents` (rule boat-seen draws 38085's canoe). A mapped
contents line is a snapshot: fixtures a room always has (a fountain, a moored ferry) sit beside loose objects that
were only passing ("has been left here", "lies here", "is lying here", a corpse, a dropped weapon or boat).

## Acceptance

- Loose-object lines in the map's contents seed no prop by default, or rank below everything the room's
  description and hand entries give, and never take a prominent place or a limit slot.
- Fixtures named in the contents (moored at a quay, a fountain, a well) still seed as now; the line between the two is
  explicit (a word list or the item database), with the reason recorded.
- The live room contents (MMapper Room.Contents, FEAT.24's loot pictures) show what is really there now.
- 38085 draws no canoe on the map's say-so alone.

## Validation

props_smoke plus a check on 38085; a count of the props that disappear map-wide, reviewed before landing.

## Decisions and evidence

Prompt: the user's message of 2026-10-17. Related: FEAT.24 (live ground items as pictures; the "selective models"
part of FEAT.24 not built yet).

## Handoff / resume

Next action: list the 93 contents rules and the rooms whose props come only from a loose-object contents line.
