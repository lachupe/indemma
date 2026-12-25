---
id: "MAPEDIT.1519"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "830fa20e0871a22f87bddcc5d0a6e880"
requested_at: "2026-12-20T18:24:30Z"
verification: {"visual": "From 117093 and inside 117690, show timber grain, visible door fittings and window trim. Both door leaves still swing clear, close and permit travel when open."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check structure_dial_smoke and house_entry_probe 117093 north, open and closed"
deep_check: "Return from the reverse approach and compare with the supplied camera"
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_house_framing.py"], "remaining": "richness is the user's call", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "89cca6448a11 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 89cca6448a11 0ac5cd094fb00306 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1519 — the doors are way too plain. the windows and walls as well

## Request and captured context

```json
{
  "context": {
    "current_room": "117093",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117093"
  },
  "created_at": "2026-12-20T18:24:30Z",
  "description": "the doors are way too plain. the windows and walls as well",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 242242,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 334.3,
      "looking_down_degrees": -1.6,
      "position": [
        -77,
        2.19,
        16
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "830fa20e0871a22f87bddcc5d0a6e880",
  "rooms": [
    {
      "authored": {
        "centre": [
          239,
          -111
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          239,
          -111,
          0.0869565233588219
        ]
      },
      "key": "mume:14062611",
      "map_id": "117093",
      "mmapper_cell": [
        239,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-20T18:24:36.416Z"
  }
}
```

## What the picture shows

**View:** The camera stands on the cobbled street of Old East Road (map id 117093), facing north-northwest (heading 334°), about 2 m up and tilted slightly down. The viewed room is the one captured, and the player appears to be looking at its green building with the open double doorway.

**What is drawn:**
- **Ground:** Grey-beige cobblestones fill the foreground and right. A pale sandy or tan patch lies on the left. A raised stone kerb runs along the base of the buildings.
- **Right (east of the doorway):** A green plank-textured wall under a thatched straw roof with a golden, shingled texture. It has one window with a dark brown frame, four panes and no shutters or sill.
- **Centre:** Two dark brown door leaves stand open at an angle. Between them is a dark opening with a patterned, floral beige wallpaper wall and a cobbled floor inside.
- **Left:** A taller dark slate-grey building with two small windows set in dark frames with shutters, and a pale wooden door with cross-bracing at ground level. A low tan wooden fence is at the far left edge.
- **Sky:** Plain blue.

**What looks wrong against the request:**
- The double doors are flat, unpanelled dark brown slabs with no moulding, hinges or handles. They should be more detailed.
- The green building's window is a bare frame with flat panes and no shutters or sill, unlike the shuttered windows on the grey building.
- The green and grey walls are mostly flat colour with faint texture. They look plain against the request.

**Also seen:**
- The door leaves look detached from the wall and stand slightly off the frame.
- The interior ceiling is dark and undefined.

**Likely target:** Old East Road (117093), the only captured room. I am fairly confident (about 75%) the request refers to the open doorway and the green building's doors, windows and walls in this room. I have no evidence about any other room.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 117093 and inside 117690, show timber grain, visible door fittings and window trim. Both door leaves still swing clear, close and permit travel when open.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1519.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 722414a14c adds straps, trim and battens. Check the closed green house and leaf motion. Keep individual visual acceptance pending.

## Note 2026-12-21

Prototype 82b7a2a0a0 checks open leaves, aperture and facade obstructions. Offline 117093 north, 117712 north and 102536 north passed 412 checks on current data. Retain for visual acceptance.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: doors are good. Walls and windows stay plain: goal 4's parts and framing.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows a door, window or wall up close: 117093-player is a distant view of the town from the fields outside it, and 117093-overview is a top-down view of roofs. The request was at eye height before the green house's open double door.
Missing view: room 117093 at eye height facing the green house's double door and window, and inside 117690 facing its door and windows
Capture plan: 5be996e2023b2077bdb68238b3e46d1efaa84fec9a2713c41a4b20c864848bbc

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_house_framing.py
- remaining: richness is the user's call
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
