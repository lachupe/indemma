---
id: "FEAT.208"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.208 — A room scale along one axis (narrow a bridge room: MAPEDIT.142)
## Goal and scope

Request: MAPEDIT.142 (the user: narrow the bridge 118738). Found by batch e4-redhorn.
Rooms: the bridge 118738 (Redhorn west, mapedit142_147_redhorn_west.json: narrowed to 0.5 on main).
Finding: a room's size has one scale for both axes, so a bridge can only be narrowed together with its length, and the player/mob area stays as wide. Wanted: a room scale along one axis (width across the deck) in the spec/room fields, applied to the room's shape and its walkable area.

## Acceptance

- A spec states a room scale along one axis; the room is narrower across and keeps its length.
- The walkable area follows.

## Validation

A small smoke of the room shape with an axis scale; capture of 118738.

## Decisions and evidence

See MAPEDIT.142 and the batch e4-redhorn note.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Carried over from FEAT.123 (2026-12-21)

Also covers: a room narrower in one direction only (a narrow bridge, a ledge, a corridor), with the player and mobs in it scaled to fit. 118738 uses it instead of the hand exception.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
