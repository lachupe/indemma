---
id: "FIX.1982"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
verification: {"scenario": "The land of a miniature draws whole under its rooms up a tree, proven by a headless probe and held by a rule test"}
topic_plan: "self"
fast_check: "a headless probe of such a room"
deep_check: "quick_gate.sh --landing"
track: "Bugfixing"
user_word: {"quote": "If no camera angle available -> close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.1982 — Rooms up a tree inside a miniature with its own land may still cut a hole in that land (suspected, instance_surround.gd)
## Goal and scope

Request: found by the review of FIX.1980 (2026-12-27), not reported by the user.
Outcome: the land of a miniature draws whole under its rooms up a tree, or this is shown to be so already.
Depends on: FIX.1980 (the same rule on the world's own floor).
Constraints: one rule, no room list.

Fact and owner: src/runtime/rooms or world instance_surround.gd:450 (plates and holes of a frame's own land)

## Acceptance

- One probe or picture of such a room says whether the land under it has a hole; if it has, the hole is gone afterwards and a test guards the rule.

## Validation

First step is the proof, by data or one picture; drawn_ground_smoke would not report it today.

## Decisions and evidence

SUSPECTED, not traced: 94 room-cells up a tree inside frames with their own land still count as plates and holes. <storage>/topics/mapedits-1226/review-1980.md, finding 3.

## Handoff / resume

Updated: 2026-12-28 14:05 (CET), handed to the session Bugfixing
Commit: none, no code
Request words: see above
Implemented: nothing; by code and data the fault does not exist in the 94 rooms up a tree (26 miniatures), see the note below.
Validation: reading only, no Godot run, not independently reviewed. Evidence: storage/bugfixing-ten-1227/fix-1982-evidence.md
Next action: probe world room 22618, which may have such a hole; then close this ticket or narrow it to that room.
Blockers / unverified: whether 22618 has the hole

## Note 2026-12-28

Checked 2026-12-28 by worker fix-1982 from code and data, no Godot run: all 94 rooms up a tree in 26 miniatures with their own land have whole land under them. frame_land.gd under_plot() only lowers land to a room's floor, never removes it. No code changed. Not independently reviewed. Apart from this ticket: world room 22618 may have such a hole, not probed. Evidence: storage/bugfixing-ten-1227/fix-1982-evidence.md

## Decisions and evidence

30 Dec, Bugfixing: by code and data no fault in the 94 rooms up a tree; the picture of 22618 was taken from under the ground and shows nothing usable.

## Closed by the user, 2026-12-29

> If no camera angle available -> close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
