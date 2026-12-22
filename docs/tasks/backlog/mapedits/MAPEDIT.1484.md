---
id: "MAPEDIT.1484"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a4ef9816bb29005669d8660b5f841223"
requested_at: "2026-12-19T23:34:30Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the baked opening centre and its 2.95 m by 3.5 m clearance against all rendered pieces."
deep_check: "Revisit 117078 at the reported camera and from adjacent rooms after exit and return. The Pony opening is visible and traversable north into 117079 and back without a leaf blocking the open way."
user_word: {"quote": "The 5 don't need a review, this was the review, close them", "day": "2026-12-21", "source": "Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778", "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# MAPEDIT.1484 — Where the heck is the entrance?

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-19T23:34:30Z",
  "description": "Where the heck is the entrance?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 229400,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358,
      "looking_down_degrees": 30.4,
      "position": [
        3490.14,
        38.26,
        1260.84
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "a4ef9816bb29005669d8660b5f841223",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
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
          244,
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:34:36.483Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 358°) from high above, tilted about 30° down. The viewed room is 117078, Sign of the Prancing Pony Inn. The view shows the inn's southern front, with the camera roughly south of it.

**2. What is drawn:**
- **Centre, north of the camera:** a long two-storey half-timbered building with blue plaster, dark timber framing, a thatched roof and several windows on both floors. This is most likely the inn.
- **East (right) of it:** a lower wing with a dark brown roof and dark timber walls. It has a small window at upper-right of its front, and no door is visible.
- **Ground in front (south):** grey cobblestones along the frontage, with a sandy dirt apron and a darker dirt track running towards the camera. A small round fountain or well sits to the right of the track.
- **Props:** three street lamp posts along the frontage (left, centre, right), a standing figure at the foot of the facade near the centre-left, and a small figure on the track.
- **Foreground:** a thatched half-timbered house in the lower right hides part of the frontage, and another thatched house sits lower left.
- **Far right and background:** hedges, a grassy garden, and more thatched roofs.

**3. What looks wrong against the request:** The request asks where the entrance is. On the drawn southern facade I see no door, only windows. The sandy apron and the figure standing against the facade near the centre suggest the entrance is there, but the wall shows no opening at that spot. The foreground house may hide it.
- **Also seen:** the foreground house overlaps the frontage; the street and track surfaces are flat without visible thresholds.

**4. Likely target:** Room 117078 (Sign of the Prancing Pony Inn). I am fairly confident the request concerns this room, since it is the viewed room and the picture centres on the inn. I am less sure which wall the entrance is meant to sit on: the southern facade near the apron is my best guess, but that is unconfirmed.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The Pony opening is visible and traversable north into 117079 and back without a leaf blocking the open way.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The Pony has a real opening with no shut state. The entrance and upper wall stay separate. The loaded probe checks contact across the previous 1.65 m head gap.

2026-12-20 local prototype. See storage/bree-joins1/pony.png and ponyroom.png. The entrance aligns with the way and remains open from each side.

2026-12-20, regenerated prototype only. From 117078 north the entrance into 117079 is an open passage. Command crossing and return passed. See storage/bree-fit1/pony.png and inside.png. The approach could use a stronger sign and threshold treatment.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1484.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Check the north Pony arch through the south return in bree_houses_probe.gd. Keep individual visual acceptance pending.

## Note 2026-12-21

User believes this was already fixed in earlier screenshots. Rechecked evidence under storage/. bree-joins1/pony.png and ponyroom.png show the opening. offline.log 117078 north to 117079 is an arch without a leaf. Treat as verification only unless concrete contrary evidence emerges. Pending independent review.

## Note 2026-12-21

Accepted by the user, 2026-12-21 16:21 CET, in the Codex House Kit chat: "The 5 don't need a review, this was the review, close them" (1484, 1485, 1487, 1489, 1513). No further review or user look is due; this replaces "Pending independent review" above. The status stays open only because tools/accept.py apply refuses a done status without a review record (task_index.py set_status, ADR 0371).

## Closed by the user, 2026-12-21

> The 5 don't need a review, this was the review, close them

Source: Codex House Kit chat, 2026-12-21 16:21 CET, session 01a290a3-bbc2-75e1-8f13-df40e1108778. Recorded by de1f7735-7aa1-43a8-b8e6-bbcdf0609d17.
