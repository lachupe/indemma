---
id: "MAPEDIT.1770"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a4db5d3319dcd2f41757b28800d3c9a1"
requested_at: "2026-12-29T19:42:37Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Walk through Bree and read the Log"}
topic_plan: "self"
fast_check: "room_card_smoke"
deep_check: "room_card_smoke"
landed: "4cd19ac156d8 2026-12-30"
landed_work: "81492117f3b2"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["room_card_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "4cd19ac156d8 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "4cd19ac156d8 2026-12-30", "scope": "6f5623ba9e67ace80091b4285acd293742338ed451d8dc800c97cbe7e701cf45", "cameras": ["117079|3488:10.88:1188.66:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1770/375208f57e739e95246872308dd6f247ab336e9e182ec2512d4679d7d3ae4b55-2026-12-31-log-with-lines-after-six-position-changes.png", "<keep>/finds/after-pictures/MAPEDIT.1770/fe009653d197dec66020727c6e6e3f45ea9aed9dbe026238195ad1fa970437d9-2026-12-31-117079-player.png", "<keep>/finds/after-pictures/MAPEDIT.1770/d1b20e296b4fa26e2f3aad88cd1ea05d011f1ed4f50174e4d97f1b36740c5464-2026-12-31-117079-overview.png"], "condition": "Walk through Bree and read the Log", "head": "8ddb2da2a6d9059837cbe8b369ac65f8af9fcf5b", "reason": "yes: the Log at the lower left shows only the four spoken lines ('before the walk', 'step 1' to 'step 3'); between them, where the mapper's tracked and confirmed positions came in, there is no 'Position tracked by MMapper' and no 'Live position from MMapper', the two lines that fill the Log in the player's picture (log-with-lines-after-six-position-changes). Shown on a test map with position messages sent by a script, not on a walk through Bree. The room pictures (117079-player, 117079-overview) show only the place, without the Log, and prove nothing for or against"}
closed: "2026-12-31"
---

# MAPEDIT.1770 — This message about position tracked by MMapper - it is not correct and it is not very much needed

## Request and captured context

```json
{
  "context": {
    "current_room": "117079",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117079"
  },
  "created_at": "2026-12-29T19:42:37Z",
  "description": "This message about position tracked by MMapper - it is not correct and it is not very much needed",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 92756,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3488,
        10.88,
        1188.66
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "a4db5d3319dcd2f41757b28800d3c9a1",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -109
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
          244,
          -109,
          0.5
        ]
      },
      "key": "mume:11103264",
      "map_id": "117079",
      "mmapper_cell": [
        244,
        -109,
        0
      ],
      "name": "Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T19:42:43.624Z"
  }
}
```

## What the picture shows

**View**
The camera stands inside the Prancing Pony Inn (map id 117079) and looks north (heading 0). It is raised about 11 units above the floor and tilted down about 46 degrees, so the floor fills the lower half of the picture and the far wall rises at the top. The player's character, Idwar, stands near the centre of the room, which matches the viewed room.

**What is drawn**
- **Floor:** brown wooden planks or tiles, warm lit, covering most of the frame.
- **Far (north) wall:** tall wooden beams with pale plaster panels between them. A wide staircase runs up through the centre of this wall, toward the top of the frame.
- **Right (east) side:** a dark wooden staircase or railing block near the right edge, around mid-height.
- **Left (west) side:** a dark vertical post or slab near the left edge, around mid-height. Its exact form is unclear.
- **Figure:** Idwar, a bearded man in a dark cloak, with a teal ring on the floor beneath him marking the position.
- **Overlay:** top-right minimap showing nearby rooms (Lodging Foyer, Lounge, Guard Tower, Weapon Shop and Metalwork). Only the Prancing Pony Inn is among the captured rooms.
- **Chat log, lower left:** repeated lines "Position tracked by MMapper (no room id)." and "Live position from MMapper."

**What looks wrong against the request**
The request says the MMapper position message is incorrect and not very much needed. That message is in the chat log, not in the 3D room. The log shows it repeated many times, each time with "(no room id)". Nothing in the room geometry is clearly wrong against the request.

**Also seen**
- A dark slab on the left wall, which may be a shadow or a stray prop.
- Dark stair block on the right, possibly overlapping the wall.

**Likely target**
The request most likely points at the MMapper tracking text in the chat log, not at room 117079. I am fairly sure (about 80%) of this, since the request echoes the wording of the log message.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Log no longer says that MMapper tracks the position; guessed and searching are still told.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1770.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 81492117f3b2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 81492117f3b2
- verdict: land
- check: room_card_smoke
- remaining: none
- source: storage/tmp/hardening/review-evening.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: room_card_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the Log area is empty in the picture after the position changes, no line of any kind shows, so it does not prove that the MMapper position lines are gone
Missing view: Bree near room 117079, HUD on: the Log at the lower left with other lines readable (a room name, a said line) after several steps with MMapper position changes
Capture plan: 5543101445b4f0d8102ec04d65a977d6b364009e59d3d91841f848b7b35d3f57

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1770/375208f57e739e95246872308dd6f247ab336e9e182ec2512d4679d7d3ae4b55-2026-12-31-log-with-lines-after-six-position-changes.png

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1770/375208f57e739e95246872308dd6f247ab336e9e182ec2512d4679d7d3ae4b55-2026-12-31-log-with-lines-after-six-position-changes.png
- <keep>/finds/after-pictures/MAPEDIT.1770/fe009653d197dec66020727c6e6e3f45ea9aed9dbe026238195ad1fa970437d9-2026-12-31-117079-player.png
- <keep>/finds/after-pictures/MAPEDIT.1770/d1b20e296b4fa26e2f3aad88cd1ea05d011f1ed4f50174e4d97f1b36740c5464-2026-12-31-117079-overview.png
