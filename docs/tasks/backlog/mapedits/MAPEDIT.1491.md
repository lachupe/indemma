---
id: "MAPEDIT.1491"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f15e3bb3569f0b41f10dcb88c8b19f56"
requested_at: "2026-12-19T23:41:10Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Identify which surface owns the distant ground and compare near and far material selection."
deep_check: "Revisit 117075 at the reported camera and from adjacent rooms after exit and return. Terrain keeps visible material variation at the reported distance and to the south-east. Preserve paths and gate clearance."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "98eadd96-ad25-5797-8023-ee0843e66119", "House Kit", "House kit", "Tickets Verification", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "75eaca60e239 2026-12-25"
landed_work: "7b89bb9e8399"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1491 — This terrain looks very plain from far away. As well as the on S E

## Request and captured context

```json
{
  "context": {
    "current_room": "117075",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117075"
  },
  "created_at": "2026-12-19T23:41:10Z",
  "description": "This terrain looks very plain from far away. As well as the on S E",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 182612,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.8,
      "looking_down_degrees": 36.8,
      "position": [
        3507.44,
        69.82,
        1340.95
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f15e3bb3569f0b41f10dcb88c8b19f56",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -113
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
          -113,
          0.0869565233588219
        ]
      },
      "key": "mume:10599315",
      "map_id": "117075",
      "mmapper_cell": [
        244,
        -113,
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
    "received_at": "2026-12-19T23:41:16.585Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and behind the scene, looking north, slightly west of north (heading 347.8°), tilted down about 37° with a 40° field of view. The viewed room is Old East Road (117075). The picture does not clearly show which room the player stands in.

**What is drawn:**
- **Centre:** A pale sandy road runs north-south, then turns east-west along the bottom edge. A translucent, pale-blue glass-like pyramid roof sits on a low grey plinth in the centre-foreground.
- **West (left):** Grey cobbled plaza ground. Brown-roofed timber-frame buildings, some with yellow-ochre walls, and a dark wooden barn-like building with an arched doorway. A stone gate tower with fences at the far left edge.
- **East (right):** Flat green-grey grass. A two-storey half-timbered house with a stone base, a round wooden door and a mossy green roof. Low hedges border the grass, and a brown stepped slab edge runs along the far right.
- **North (far):** A long timber-frame hall with a yellow roof and a blue-grey lower storey. Further back are more roofs, a small well, and a flat green-grey plain.
- **South (near):** Large brown roofed buildings in the foreground, with a stone wall and fence on the right.
- **Far field:** Uniform green-grey ground with almost no texture or props, which matches the request's complaint.

**What looks wrong against the request:** The request says the terrain looks very plain from far away, and asks for something "on S E" (southeast; the wording is garbled). The far green plain is flat and untextured. The southeast corner (bottom right) has bare grass and a flat brown slab. The glass-like pyramid roof looks semi-transparent and unfinished compared with the solid buildings around it.

**Also seen:** Brown stepped slabs float at the top-left and top-right edges of the terrain, like terrace edges with no ground under them. A flat brown slab sits in the far right with a fence. Some buildings overlap at the bottom-left.

**Likely target:** Old East Road (117075), since it is the only captured room. I am moderately sure, but the request is too garbled to be certain. The far green terrain and the southeast corner are the most likely pieces it points at.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Terrain keeps visible material variation at the reported distance and to the south-east. Preserve paths and gate clearance.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype, pending review. 534bb18efc and bd22b8f1fc add soil and grass variation and join shallow dry rises. See <storage>/bree-slope1/1491.png and south.png. Distant steep terraces remain visible. Review again before accepting.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1491.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Check the graded street surfaces at distance and to the south-east. Keep individual visual acceptance pending.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: beyond the town the land is still plain from afar: the top right of 117075-player and the whole right third of 117075-overview show bare smeared brown and green ground with no fields, trees, rocks or paths, and the south-east plot by the tower house is a flat lawn.

Look at: room 117075, the far terrain east and south-east at eye height and from above

Pictures:
- <storage>/verify-queue/deepseek-1224/b18/MAPEDIT.1491/117075-player.png
- <storage>/verify-queue/deepseek-1224/b18/MAPEDIT.1491/117075-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Still wrong: from 117075 the land beyond the town and to the south east is bare smeared brown and green, no fields, trees or paths. No commit addressed this ticket.

## Note 2026-12-24

Re-fix 2026-12-24, branch mapedit/refix-a-1224 @ 2c4d3b4f28. Cause: the land round the Bree frame is frame land, which gets soil noise only and no scatter. Change: src/runtime/world/frame_fields.gd adds field parcels (tints), hedges and trees where at least a quarter of nearby rooms are FIELD. No paths added. UNVERIFIED: GDScript not parsed or run; no gate, tests (frame_land, warm) or pictures.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
