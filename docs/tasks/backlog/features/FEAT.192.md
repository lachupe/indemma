---
id: "FEAT.192"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.192 — Weather on the ground (water, snow) shown dynamically, not as a prop
## Goal and scope

The user, 2026-11-03, on the sorted review of the map's room contents: "There is a lot of water on the ground." (57 rooms), "There is some snow on the ground." (163) and "There is a lot of snow on the ground." (86) are weather conditions and are to be represented dynamically, not baked as props.

Today: the three lines are live lines of kind `weather` in data/items/room_objects.json (kept out of the loot heap and out of the baked props).

Design to settle: a ground coat (a snow or wet layer on the room's ground, light, graded, per the muted look) driven by the live room contents and the weather state, so it appears and melts with the weather; the lines say "some" and "a lot", which is the depth. The pool lines ("a small pool of water has collected on the ground") are the same family and wait for the user's say.

## Acceptance

- Entering a room whose contents carry one of the lines shows a ground coat of that depth; leaving the weather or the line removes it.
- No static prop is baked for these lines.

## Validation

A rule test of the line to depth mapping; a live look in a snow room (Rhudaur or the Misty Mountains).

## Handoff / resume

Updated: 2026-11-03 (play-test session)
Commit: none
Implemented: only the data classification (live_lines, kind weather)
Validation: none
Next action: after the ARCH.22b folder split (no new src/ work before it), a worker designs the ground coat
Blockers / unverified: the folder split; whether the pools join

## Refresh 2026-12-22

The wait for the folder split (ARCH.22b) is over: src/runtime and src/shared stand on main. The rest of the "Next action" can start.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
