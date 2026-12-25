---
id: "MAPEDIT.1500"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "33ecb4d49f9f18d9fb63bf318079fe3e"
requested_at: "2026-12-19T23:48:03Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare half-width bounds to the west wall and fade state."
deep_check: "Revisit 103261 at the reported camera and from adjacent rooms after exit and return. The west wall encloses the back room."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "7c4a451e-0873-4d92-a545-1ee16629f816", "House Kit", "House kit", "Mapedits", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1500 — The wall to the west disappeared

## Request and captured context

```json
{
  "context": {
    "current_room": "103261",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103261"
  },
  "created_at": "2026-12-19T23:48:03Z",
  "description": "The wall to the west disappeared",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 191338,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 323.2,
      "looking_down_degrees": 31.3,
      "position": [
        3053.91,
        17.34,
        -410.06
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "33ecb4d49f9f18d9fb63bf318079fe3e",
  "rooms": [
    {
      "authored": {
        "centre": [
          215.75,
          -8
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          216,
          -8,
          0
        ]
      },
      "key": "mume:7731901",
      "map_id": "103261",
      "mmapper_cell": [
        214,
        -8,
        0
      ],
      "name": "Cluttered Back Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:48:09.390Z"
  }
}
```

## What the picture shows

**View:** The camera stands northwest of the room (heading 323°, so north is up-left in the picture) and looks down at about 31°, from a fairly high vantage. The viewed room is 103261, Cluttered Back Room, the only captured room. The player's figure stands inside it, marked by a glowing ring on the floor.

**What is drawn:**
- **Floor:** Wooden plank boards, warm brown, on a raised platform. The planks run past the pale walls on the right and into the foreground. Cobblestone surrounds the room outside.
- **Far walls (north/east, top of picture):** Pale sandstone-block walls. One runs from upper-left to the centre-right, and a second runs along the right side, meeting a shorter wall with a stone-arched opening.
- **Near/left walls (south/west, left of picture):** A thick, weathered grey-stone wall runs from a square pillar at the bottom-centre toward the upper-left. Its lower part looks faded and partly see-through.
- **Right-foreground wall:** A low wall with a pillar at its end, fading toward the bottom-right.
- **Props:** Dark wooden cabinets and chests near the back-left, a dark bench, a small black box, a dark crate near the front, a small table with a stool in the foreground, a lantern on the left wall.
- **Figure:** The player, standing near the centre.
- **Labels:** None visible.

**What looks wrong against the request ("The wall to the west disappeared"):**
- The west wall, the left-side wall running from the front pillar toward the upper-left, is still drawn, but it is faded and partly transparent in its lower part. It looks half-removed rather than cleanly gone.

**Also seen:**
- A translucent grey slab runs along the bottom-right foreground, beside the right-hand wall.
- The right-hand wall segment near the arched opening looks slightly misaligned with the floor edge.

**Likely target:** Room 103261 (Cluttered Back Room, mume:7731901). I am fairly confident (about 75%) it is the room in question, since it is the only captured room. The west wall is the most likely piece the request refers to. This reading depends on which side of the room counts as west, which I inferred from the heading and could be wrong.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The west wall encloses the back room.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1500.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Inspect the west side of 103261 with and without the foreground cutaway. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

Release 3695962465 contains wall and lining on both sides of 3905 east and 103261 west. Only one side owns a crown. Local 9c3b5a3c5a shares visibility between enclosed rooms on the same storey in the same frame. Hold for the two-sided in-game check and a picture on the corrected build.

## Note 2026-12-21

Fornost 103261/3905 on ed272faa163e. DeepSeek review and independent Godot offline check with retained instance transforms. 11 of 11 mesh samples hit from each side along the actual common span at eye level. storage/topics/feat-633/review-43/face-final.txt. Check cutaway and original camera in face-review.views after clearance.

## Note 2026-12-22

Cause found 2026-12-22, storage topics/feat-633/review-43/claude-1221/partial-reports.md. The empty frame is the neighbour house outside window showing through the shared wall. Being fixed on fix/partial-reports-1222.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (103261) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1500): an unchanged room cannot pass, so it is open again.

## Outcome 2026-12-24: met

On main since 2026-12-21 (27d3a91d84) and 2026-12-22 (8da7e2c83b). Needs a picture: 103261 west.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
