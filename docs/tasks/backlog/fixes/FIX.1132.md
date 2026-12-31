---
id: "FIX.1132"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a room the client cannot find in the map is listed once with its server id"}
topic_plan: "self"
fast_check: "position_sync_smoke"
deep_check: "landing gate"
track: "Bugfixing"
landed: "59f4e269280e 2026-12-31"
requests: []
dropped_requests: ["FIX.1129"]
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "Bug fix tickets", "worker FIX.1132"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "96c9af9449", "verdict": "land", "check": ["position_sync_smoke"], "source": "<storage>/topics/bugfixing-1230/review-325.md", "landed": "59f4e269280e 2026-12-31", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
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

## Note 2026-12-24

Part one landed 2026-12-24 (9f574f199c): the client lists every room it cannot find in the map, once, in user://unknown_rooms.json on the player's machine (server id, name, day). Open, the user's decision and not urgent: which map source gives the missing rooms; look at the list after some play first.

## Note 2026-12-30

30 Dec, Bugfixing. The user, 2026-12-30, on the question where to get the missing rooms: 'they are in one of the maps though!' Checked, and right: this ticket's premise is wrong. The Halls of Mandos (server id 10578781) is room 123251 of our map since 5c29780699 (2026-12-11), taken from MUME's own map (github.com/MUME/arda), which MMapper's build holds on arch at MMapper/build-frontend/map/arda; a request of 2026-12-13 already names 123251 as the player's room (FIX.1129). Not found out: why the live test of 13 Dec still fell back to 1187 (an older map on the laptop is a guess). Compared by server id: the nazgum-faine map has no room we lack, the adra map 5, MUME's own map 68 (forest, river and ferry rooms among them); not checked whether these are old ids of rooms we hold. No map source is to be asked of the user. Next: compare the 68 with our rooms by name and place; then a live look at 123251.

## Note 2026-12-30

30 Dec, Bugfixing. The user: 'one of the logs i've been in yasterday has hall of mandos'. Right: four requests sent from the running game on 29 Dec 2026, 15:35 to 15:37 UTC, name current_room 123251, Halls of Mandos (server id 10578781), as the player's room (MAPEDIT.1652 to 1655). So the client places the player there and does not fall back to 1187. Both acceptance lines are met: the room is in the map with its server id, and rooms the client cannot find are listed (9f574f199c, reviewed).

## Note 2026-12-30

Review 318 (30 Dec): both acceptance lines are met, may close. The landed commit 9f574f199c names it with Refs only; the next Bugfixing landing carries its Fixes trailer.

## Request link 2026-12-31

The text only says the fault was found during FIX.1129's live test; it is no request of that ticket. (requests none. dropped FIX.1129, which held requests of its own that are not settled there)

## Independent review 2026-12-31 · 96c9af9449 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 96c9af9449
- verdict: land
- check: position_sync_smoke
- source: <storage>/topics/bugfixing-1230/review-325.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
