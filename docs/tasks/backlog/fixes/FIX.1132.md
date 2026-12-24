---
id: "FIX.1132"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
stage: "in-progress"
branch: "fix/1132-list-unknown-rooms-1224"
worktree: "mume3d-bf-1132"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1132", "branch": "fix/1132-list-unknown-rooms-1224", "started": "2026-12-24T20:25:56Z"}
verification: {"scenario": "a room the client cannot find in the map is listed once with its server id"}
topic_plan: "self"
fast_check: "position_sync_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1132"]
review: {"reviewer": "fresh reviewer 1132", "day": "2026-12-24", "sha": "9f574f199cde", "verdict": "land", "check": ["position_sync_smoke"], "remaining": "the map source for the missing rooms (the user's decision)", "source": "storage/topics/bugfixing-1223/review-1132.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
---

# FIX.1132 — Halls of Mandos (and other rooms added since the community maps) are not in our map; the client falls back to room 1187
## Goal and scope

Found in the FIX.1129 live loot test (2026-12-13): after the Khuzur change the Halls of Mandos room is not in our map, so the
client falls back to the barn #1187. The maps we hold (`.mm2` on arch and the laptop: Nazgum, Faine's combined map, Pandora)
are community merges; none holds the room. No official mume.org map file is on either machine, and nothing was downloaded
(the user said no: ticket it and stop the live session).

Open: which source gives the post-Khuzur rooms (the user's own decision; a download needs the user's yes), and how the other
unknown rooms are found (a list of the rooms where the client had to fall back, from live play). If the rooms must be mapped by
hand, MMapper's auto-map mode in the sandbox saves server ids, names, descriptions and exits, merged into our map as separate
'found' rooms placed afterwards.

## Acceptance

- The Halls of Mandos room exists in the map with its server id; the client no longer falls back to #1187 there.
- A way to list fallback rooms from play is decided (or ticketed).

## Validation

Named checks: position_sync_smoke (a room the client cannot find in the map is listed once with its server id) and profiles_smoke (through the real session).

## Capture

Room: unknown, ask the ticket's owner (the Halls of Mandos is not in the map yet).

## Independent review 2026-12-24 · 9f574f199cde · fresh reviewer 1132

- reviewer: fresh reviewer 1132
- day: 2026-12-24
- sha: 9f574f199cde
- verdict: land
- check: position_sync_smoke
- remaining: the map source for the missing rooms (the user's decision)
- source: storage/topics/bugfixing-1223/review-1132.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
