---
id: "FIX.2159"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "With Discovery on, no row of the window names an unfound way; found, the row is there"}
topic_plan: "self"
fast_check: "the smoke"
deep_check: "the smoke over all hidden ways of the map"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/bugfixing-nobake-1228e"
worktree: "mume3d-bf-1776"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/bugfixing-nobake-1228e", "started": "2026-12-28T11:28:12Z"}
---

# FIX.2159 — The room details window names a hidden way up or down before it is found
## Goal and scope

Request: found by the review of FIX.2148, 2026-12-28.
Outcome: the room details window (RoomDossier, src/runtime/features/room_dossier.gd ways()) says nothing about a way the player has not found.
Constraints: ADR 0504.
Fact and owner: way.shut_floor's question, KnownWays.hidden_way

## Acceptance

- No row of the window (Way, Arrow, Road, Door, and the other sections) names or hints at an unfound hidden way; once found, the row is there.
- Every section of the dossier is read for the same leak, counted over the map's hidden ways, all six directions.

## Validation

A smoke over the hidden ways of the map with Discovery on, found and unfound.

## Decisions and evidence

- 2026-12-28: ways() asks BakedRooms.visible only for "Way up" and "Way down"; the window is opened from map_explorer.gd.

## Handoff / resume

Next action: red smoke, then ask KnownWays.
Blockers / unverified: none
