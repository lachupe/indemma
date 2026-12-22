---
id: "MAPEDIT.1489"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1daba17f30c11e96717af5787df9428f"
requested_at: "2026-12-19T23:37:50Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Verify both openings against their baked arch spans and check from inside."
deep_check: "Revisit 117081 at the reported camera and from adjacent rooms after exit and return. The stable entrance north is visible from the street, with a clear way through 117613 to 117614. No phantom leaf in either arch."
user_word: {"quote": "The 5 don't need a review, this was the review, close them", "day": "2026-12-21", "source": "Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778", "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# MAPEDIT.1489 — also no entrance N

## Request and captured context

```json
{
  "context": {
    "current_room": "117081",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117081"
  },
  "created_at": "2026-12-19T23:37:50Z",
  "description": "also no entrance N",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 222702,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.8,
      "looking_down_degrees": 36.8,
      "position": [
        3515.17,
        52.52,
        1265.57
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "1daba17f30c11e96717af5787df9428f",
  "rooms": [
    {
      "authored": {
        "centre": [
          245,
          -110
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
          245,
          -110,
          0.347826093435287
        ]
      },
      "key": "mume:3936837",
      "map_id": "117081",
      "mmapper_cell": [
        245,
        -110,
        0
      ],
      "name": "Cobble Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:37:56.123Z"
  }
}
```

## What the picture shows

**View**
The camera stands high and well back, looking north-northwest (heading 347.8°) and angled about 37° down. The viewed room is Cobble Street (117081), which appears to be the cobbled plaza in the lower centre of the view. The translucent pyramid sits over that plaza and may be a room marker or an exit indicator (a guess).

**What is drawn**
- **Viewed room, ground:** large grey cobblestone plaza in the centre and lower right. A sandy dirt track runs along its north-west edge.
- **North side (far, upper centre):** a long blue half-timbered building with a yellow-brown tiled roof, and a darker brown timber house at its east end. Between them and the plaza lies a dirt path. No clear doorway is visible on the plaza's north face in this view.
- **Centre:** a small stone fountain on the sandy ground, and lamp posts near the plaza edge.
- **East (right):** a yellow-roofed house with a dirt yard, a hedged garden, and a grey dome-like monument.
- **South (near, bottom):** a brown-roofed timber building partly hidden by the translucent pyramid.
- **Far background:** more roofs, hedges and a sloped terrain edge at the top right.

**What looks wrong**
- **Translucent yellow pyramid:** a large see-through pyramid covers the south-centre of the plaza. It looks like an overlay or marker, not a building. The request ("also no entrance N") suggests the north exit of Cobble Street should be absent, so this pyramid may be an arrow or marker drawn for the north exit. This is unconfirmed because the view does not show the exit clearly.
- **Also seen:** the pyramid hides much of the plaza and the south building, so no walls or doors on the south side can be checked.

**Likely target**
- Cobble Street (117081) is the room most likely meant, with high confidence since it is the current and viewed room.
- The north exit or the translucent pyramid is the likely piece in question. Confidence is low, because the picture alone does not show whether a north entrance exists.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The stable entrance north is visible from the street, with a clear way through 117613 to 117614. No phantom leaf in either arch.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The stable uses the recorded openings. The local visit checks both approaches and support across the previous 1.20 m head gap.

2026-12-20 local prototype. The open stable arch is visible in storage/bree-joins1/stable.png. The cutaway still depends on camera direction.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1489.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Use the 117081 to 117614 stable sequence in bree_houses_probe.gd. Keep individual visual acceptance pending.

## Note 2026-12-21

User believes this was already fixed in earlier screenshots. Rechecked evidence under storage/. kit-remains-shots/north.png and bree-joins1/stable.png show the arch. offline.log has both arch ways 117081 north through 117613 to 117614, no leaf. Preserve the stable location. Treat as verification only unless concrete contrary evidence emerges. Pending independent review.

## Note 2026-12-21

Accepted by the user, 2026-12-21 16:21 CET, in the Codex House Kit chat: "The 5 don't need a review, this was the review, close them" (1484, 1485, 1487, 1489, 1513). No further review or user look is due; this replaces "Pending independent review" above. The status stays open only because tools/accept.py apply refuses a done status without a review record (task_index.py set_status, ADR 0371).

## Closed by the user, 2026-12-21

> The 5 don't need a review, this was the review, close them

Source: Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778. Recorded by de1f7735-7aa1-43a8-b8e6-bbcdf0609d17.
