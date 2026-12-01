---
id: "FEAT.191"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.191 — Stationary mobs that look like things (a supermob tree): a prop from afar, the live figure when observed, nothing when dead
## Goal and scope

The user, 2026-11-03, on "A tall willow tree with gnarled branches stands here": it is a supermob. It does not move, so drawing it from afar as a prop is right; but when the player enters the room it is a mob figure (Room.Chars) again, so the prop and the figure would both be drawn, and when it fights and dies it becomes a corpse while the map's static prop would still stand. More lines of the map's room contents are probably the same (named trees that "stand here", statues, boulders that attack).

Today (FIX.349): such a line is kept out of the baked list (data/items/room_objects.json, section stationary_mobs) so nothing is drawn twice or stale.

Design to settle with the user:
- A list of stationary mobs (the line, or the mob database entry flagged stationary), with the prop kind to draw from afar.
- At a distance (a room the player is not in and does not observe) the prop stands for the mob as last known.
- In a room that is observed (the player is there, or sees its people) the live figure replaces the prop: the prop is hidden while Room.Chars lists the mob, and gone when it does not (dead, or not respawned yet).
- Its death is remembered per room (a corpse, a respawn time from the mob database) so the prop does not come back until the mob would.

## Acceptance

- Entering the room never shows both the prop and the figure of the same creature; after its death the prop is gone and the corpse is the usual lootable corpse; the prop returns by the respawn rule or at the next login.
- Which lines are stationary mobs is data the user maintains (the sorted review's tree and statue groups), not code.

## Validation

A rule test of the swap (prop shown, figure present: prop hidden; figure gone: prop gone), a live look at the willow's room with the user's say (it fights: never attack).

## Handoff / resume

Updated: 2026-11-03 (play-test session)
Commit: none
Implemented: nothing (the willow line is only kept out of the baked list)
Validation: none
Next action: the user marks which trees and statues of the sorted review are creatures; a worker then designs the swap with Room.Chars
Blockers / unverified: which lines are creatures; the respawn data
