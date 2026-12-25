---
id: "MAPEDIT.1122"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Tickets Verification"
request_id: "6dd11dce85a627f9a40adbf6583e20f5"
requested_at: "2026-11-20T00:23:09Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
stage: "in-progress"
branch: "mapedit/refix-d-1224"
worktree: "mume3d-refix-d"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-d", "branch": "mapedit/refix-d-1224", "started": "2026-12-24T16:06:04Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "391b3f11f5", "verdict": "land", "remaining": "bake; pictures 21921, 21446, boats", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
---

# MAPEDIT.1122 — this should be elven place

## Request and captured context

```json
{
  "context": {
    "current_room": "21921",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21921"
  },
  "created_at": "2026-11-20T00:23:09Z",
  "description": "this should be elven place",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6dd11dce85a627f9a40adbf6583e20f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          444,
          -160
        ],
        "frame": "space:hythe-on-the-celebrant",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hythe-on-the-celebrant",
        "position": [
          444,
          -160,
          -1
        ]
      },
      "key": "fp:a0fade23c24e",
      "map_id": "21921",
      "mmapper_cell": [
        444,
        -160,
        -1
      ],
      "name": "Hythe on the Celebrant"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:23:14.512Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> yeah, still not elven.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: room 21921 is still a plain human-style timber room with plank floor, brown wood-framed walls, a stone/metal column, a bench and a table; nothing elven is visible in any picture

Look at: room 21921, the whole interior (21921-close, 21921-play-north, 21921-play-south)

Pictures:
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-play-north.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-play-south.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-overview.png
- <storage>/verify-queue/deepseek-1224/b30/MAPEDIT.1122/21921-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked twice (reviewer and verification session) on main 8cbc59f499. Already right: the elven boathouse (Hythe_Boathouse_Elven) is drawn outside, on the water at the east way of 21446, through the layout_hand portal row plus ba06c0c142 and 3bdaba1660 (FIX.785/FIX.797). No picture here shows it. Still wrong: the inside of the Hythe 21921 (storey -1, frame space:hythe-on-the-celebrant) is the default timber hall: dark plank walls, plank floor, a black column, a bench and a table (21921-close). No commit ever changed its wall kit or props (git log --grep=MAPEDIT.1122 shows only the boathouse commits). Look at: the space's wall/floor kit and props for space:hythe-on-the-celebrant, which need an elven kit (white stone, pale wood, the moored boats the words name). Also add a 21446-looking-east picture of the boathouse.

## Note 2026-12-24

Re-fix on mapedit/refix-d-1224 @ 391b3f11f5: hand materials line for 21921 (elven, dressed stone, pale timber roof, plank floor) and suppress column, in data/overlays/layout_hand.json. Unchecked: no tests, bake or picture run. Waits on model: item:narrow-grey-boat (moored boats). Still needed: 21921 inside picture and 21446 looking east at the boathouse.

## Independent review 2026-12-25 · 391b3f11f5 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: 391b3f11f5
- verdict: land
- remaining: bake; pictures 21921, 21446, boats
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec
