---
id: "MAPEDIT.1497"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f435b94a3827e040538e432b6ad90457"
requested_at: "2026-12-19T23:45:47Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare half-depth bounds to the structural side and its visibility."
deep_check: "Revisit 119654 at the reported camera and from adjacent rooms after exit and return. The chamber has a continuous north wall."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "7c4a451e-0873-4d92-a545-1ee16629f816", "House Kit", "House kit", "Mapedits", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1497 — northern wall is gone

## Request and captured context

```json
{
  "context": {
    "current_room": "119654",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119654"
  },
  "created_at": "2026-12-19T23:45:47Z",
  "description": "northern wall is gone",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 217088,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.5,
      "looking_down_degrees": 40.3,
      "position": [
        3084.81,
        21.44,
        -346.27
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f435b94a3827e040538e432b6ad90457",
  "rooms": [
    {
      "authored": {
        "centre": [
          219,
          -11.75
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          219,
          -12,
          0
        ]
      },
      "key": "mume:13708690",
      "map_id": "119654",
      "mmapper_cell": [
        219,
        -12,
        0
      ],
      "name": "Arvedui's Memoir Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:45:53.250Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 7.5°, slightly east of north) from a high angle, tilted about 40° down. The viewed room is Arvedui's Memoir Chamber (map id 119654), which sits near the centre of the picture. The player figure stands inside it near its north edge. The camera position (3084, 21, -346) does not match the room's display position (219, -12, 0), so the two may use different frames.

**What is drawn:**
- **Viewed room:** Wooden plank floor in the lower centre. Pale stone-block walls form its south and east sides. Its north side is a translucent, ghosted wall running across the centre, from about x 540 to 1160, with stone pillars at both ends.
- **North, beyond the room:** Cobblestone street. A yellow-lit sign or paper stands on a small lectern-like stand (about x 808, y 330). Brown domed objects (baskets or barrels) sit at the far left and near the right pillar. A dark bench lies near the left pillar.
- **Northeast and northwest:** A wooden-floored yard with a low grey border at the top left. A stone building with a window at the top right.
- **West:** A room with stone walls, a brown wooden door, and cobblestone floor.
- **East:** A room with wooden floor, a brown door, and a wall lamp.
- **Player:** A small dark figure with a cyan ring at the centre of the room.

**What looks wrong against the request ("northern wall is gone"):**
- The north wall of 119654 is still drawn, but as a semi-transparent ghost rather than absent. Its stones look faded.
- The pillars at both ends of the north wall are still standing.
- Dark cracked patches on the east end of the north wall look like damage.

**Also seen:**
- Ghosted wall overlaps the south-side floor edge, making the room boundary unclear.
- Possible overlapping wall pieces near the east corner.

**Likely target:** Arvedui's Memoir Chamber, 119654 (viewed and current room). Confidence is fairly high, since it is the only captured room and it is the viewed room. The exact wall piece is a guess: the translucent north wall.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The chamber has a continuous north wall.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1497.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Inspect 119654 north at the original angle and from the street. Distinguish a missing wall from the foreground cutaway. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

Release 3695962465 contains wall and lining on both sides of 3858 south and 119654 north. Only one side owns a crown. Local 9c3b5a3c5a shares visibility between enclosed rooms on the same storey in the same frame. Hold for the two-sided in-game check and a picture on the corrected build.

## Note 2026-12-21

Fornost 119654/3858 on ed272faa163e. DeepSeek review and independent Godot offline check with retained instance transforms. 11 of 11 mesh samples hit from each side along the actual common span at eye level. storage/topics/feat-633/review-43/face-final.txt. Check cutaway and original camera in face-review.views after clearance.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (119654) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1497): an unchanged room cannot pass, so it is open again.

## Outcome 2026-12-24: met

On main since 2026-12-21 (27d3a91d84): the shared wall shows from either room. Needs a picture: 119654 north.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
