---
id: "MAPEDIT.1162"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f999f62de9310dfe4872a2748c7ce7f7"
requested_at: "2026-11-23T00:16:07Z"
covered_by: "FIX.798"
landed: "369596246582 2026-12-21"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "98eadd96-ad25-5797-8023-ee0843e66119", "AGY mapedits+fixes", "Ten map edits 1227", "Tickets Verification", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
user_word: {"quote": "1 close", "day": "2026-12-27", "source": "chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-27"
---

# MAPEDIT.1162 — dense and nearly impassable undergrown. I see none

## Request and captured context

```json
{
  "context": {
    "current_room": "112121",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112121"
  },
  "created_at": "2026-11-23T00:16:07Z",
  "description": "dense and nearly impassable undergrown. I see none",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f999f62de9310dfe4872a2748c7ce7f7",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -57
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          599,
          -57,
          4.00815200805664
        ]
      },
      "key": "mume:12640534",
      "map_id": "112121",
      "mmapper_cell": [
        599,
        -57,
        0
      ],
      "name": "Thorny Promontory"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T00:16:12.439Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: cover: dense, nearly impassable undergrowth

## Outcome (2026-11-23)

Partly met by branch fix/cover-accents: 112121 now keeps its read `thicket` (whole) and `thorns` (patches) on the ground, which shows from the play camera. At eye level the room looks almost the same, so it does not yet read as dense, nearly impassable undergrowth. Keep this ticket open for standing undergrowth.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): standing undergrowth ("dense and nearly impassable") needs a new standing vegetation kind or a cover rule; the ground accents thicket and thorns are already read (fix/cover-accents). No hand lever for it: vegetation track.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Yeah, only on the sides, does not really cover

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: room 112121's ground is mostly open dirt/rock with only sparse low plants and one or two bushes; there is no dense undergrowth covering the room, only trees/bushes at the sides

Look at: room 112121, the ground under the player at eye height (112121-close, 112121-play-south, 112121-play-north)

Pictures:
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1162/112121-play-north.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1162/112121-play-south.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1162/112121-overview.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1162/112121-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked twice (reviewer and verification session) on main 8cbc59f499. Already right: thick trees and thorny bushes close the room's north side and its east and west edges (112121-close top, 112121-play-north). A few young conifers now stand in the open part (112121-play-south). Still wrong: the floor where the player stands is open grey rock with one small bush (112121-close centre), exactly the user's 'only on the sides, does not really cover'. Look at: FIX.798 step 3. The read thicket (whole) and thorns (patches) reach only the ground paint and the side barriers. Standing undergrowth must cover the floor (a standing vegetation kind or a cover rule that plants across the floor).

## Note 2026-12-24

mapedit/refix-h-1224: under=whole now also lays low shrubs (height <= ActiveArea.LOW, step 0.75) across the whole floor; tall shrubs stay at the sides. Unchecked: no tests, gate, bake or pictures run (machine held). The play area keeps about 35% of low pieces on the disc and ways, so density there may need a picture check.

## Independent review 2026-12-25 · ee8f748283 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: ee8f748283
- verdict: land
- check: active_area_smoke
- remaining: picture 112121; frame cost unmeasured
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Verification 2026-12-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the middle of 112121 is open stony ground with small flat leaves; dense growth is only round the sides (112121-close)

Pictures:
- <storage>/verify-queue/refix-1227/MAPEDIT.1162/112121-close.png

## Note 2026-12-27

2026-12-27, not re-fixed: the cause is wider, FIX.1999.

## Note 2026-12-27

Blocked on user decision on FIX.1999 (ADR 0503 walking-disc cap 0.3 / 35% vs impenetrable undergrowth).

## Decision 2026-12-27

User chose option 1 in chat (2026-12-27): keep ADR 0503 as-is (walking disc stays clear; FIX.1999 closed). Supersedes the 2026-12-24/2026-12-27 rework notes asking to fill the middle of the walking disc; any remaining work on MAPEDIT.1162 is perimeter-only outside the walking disc.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o112121, s112121: dense growth on the north and west edges; the middle stays clear by the decision of 2026-12-27. Looks met as decided; waits for the user's look. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Closed by the user, 2026-12-27

> 1 close

Source: chat, answering: Can I close 1062, 915, 1188, 1244 and 1162? They look fixed in look-1227.jpg. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
