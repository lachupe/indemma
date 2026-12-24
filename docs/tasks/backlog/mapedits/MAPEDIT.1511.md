---
id: "MAPEDIT.1511"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "617aa1ac5e08139d4d80338751cd0227"
requested_at: "2026-12-19T23:52:11Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare 11567 floor, foundation and terrain heights."
deep_check: "Revisit 11509 at the reported camera and from adjacent rooms after exit and return. The mansion north sits on supported ground without daylight under the base."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1511 — This mansion to the north also flies in the air

## Request and captured context

```json
{
  "context": {
    "current_room": "11509",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11509"
  },
  "created_at": "2026-12-19T23:52:11Z",
  "description": "This mansion to the north also flies in the air",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 291394,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 43.9,
      "looking_down_degrees": 39,
      "position": [
        2933.72,
        34.86,
        2606.38
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "617aa1ac5e08139d4d80338751cd0227",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -196
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          211,
          -196,
          0
        ]
      },
      "key": "mume:3153083",
      "map_id": "11509",
      "mmapper_cell": [
        211,
        -197,
        0
      ],
      "name": "Master Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:52:17.471Z"
  }
}
```

## What the picture shows

**1. View:** The camera is elevated and tilted down about 39°, looking northeast (heading 43.9°). The player's figure, marked by a cyan ring, stands near the bottom centre on the cobbled square. The viewed room is most likely 11509 "Master Road", though the picture alone does not confirm it.

**2. What is drawn:**
- **Ground:** Grey-brown cobblestone covers the central square and most of the picture.
- **Mansion (ahead-left of the view, north of the player):** A large timbered stone house with a steep brown roof, arched dark doorway and windows. It sits on a flat grey-green square enclosed by low stone walls. A dark shadow lies beneath its base, and the green surface below it appears to be a separate plane.
- **Pillars:** Four stone columns stand near the player, roughly left, right and ahead.
- **Walls:** Pale white-plastered walls and buildings line the top-left and top. Stone-rimmed walls enclose several green-grey pools to the right and top.
- **Water and drop:** A wide green-grey channel runs along the bottom and bottom-right, bounded by a stone embankment with steps. Dark water lies at the far left edge.
- **Figures and props:** A small statue or figure stands at top-centre, near a well-like object. A small figure stands by the mansion's entrance.

**3. What looks wrong against the request:** The request says the northern mansion "flies in the air". The mansion's base is set over the green-grey square with a shadow beneath it, so it appears raised above the ground. This is likely the floating piece.

**Also seen:** The green-grey squares look like flat, possibly water or sunken, surfaces. The embankment and channel at the bottom show a sharp edge where the cobblestone meets the lower green plane.

**4. Likely target:** The mansion itself, probably in or near room 11509 "Master Road" (guess; the context lists no other rooms). Confidence: moderate. The mansion is not a captured room, so its own id is unknown.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The mansion north sits on supported ground without daylight under the base.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1511.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Check the north mansion from 11509 and at eye level. Confirm the full footprint rests on supported ground. Keep individual visual acceptance pending.

## Note 2026-12-21

Mansion 11509 north to 11567. Instance bed probe mansion-run.txt in storage/topics/feat-633/review-43 passed seven checks. 350 bottom vertices with quadrant minima 20 to 22.45 mm above bed, flush doorway and zero blockers. No runtime change warranted by probe. Await pictures and review.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
