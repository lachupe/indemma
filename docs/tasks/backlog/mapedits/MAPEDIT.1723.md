---
id: "MAPEDIT.1723"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0e36a3ee7a727d69e3963e123290db9c"
requested_at: "2026-12-29T01:05:47Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2245"
---

# MAPEDIT.1723 — Why are we still using the old wall kit?

## Request and captured context

```json
{
  "context": {
    "current_room": "11567",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11567"
  },
  "created_at": "2026-12-29T01:05:47Z",
  "description": "Why are we still using the old wall kit?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 184176,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 69.5,
      "looking_down_degrees": 29.5,
      "position": [
        2838.74,
        25.63,
        2599.44
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0e36a3ee7a727d69e3963e123290db9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          206,
          -196.5
        ],
        "frame": "space:the-inner-yard",
        "size": [
          1,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-inner-yard",
        "position": [
          206,
          -197,
          0
        ]
      },
      "key": "mume:16383457",
      "map_id": "11567",
      "mmapper_cell": [
        206,
        -196,
        0
      ],
      "name": "The Inner Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:05:53.988Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the yard and looks north-east (heading 69.5°, roughly east-north-east). It is raised and tilted down about 30°, so the whole yard and the mansion behind it are visible. The player's room is The Inner Yard (map id 11567), and the view is centred on it.

**What is drawn:**
- **Ground:** A large square of grey-tan flagstones fills the middle of the picture, with a paler paved strip running along the mansion. The land outside the yard is dry, tan earth and grass.
- **Fountain:** Near the centre-left of the yard is a round grey concrete basin with a small raised spout.
- **Ferns and plants:** Small green plants stand at the edges, with a few by the walls at the lower right.
- **Perimeter walls (south and east/right of view):** Low walls of rounded, mottled yellow-grey and dark stones, like rubble. They are chunky and bulging, with irregular tops.
- **Mansion (north and far side):** Large grey-slate roofed building with wooden corner posts. A pale stone doorway opens into the middle of the front wall, and a wide black iron-barred gate sits on the right (east) side. A flat-roofed, cream-coloured wing projects to the right.
- **Label:** "→ Master Road" is drawn on the ground at the right-hand side, outside the east wall.

**What looks wrong against the request:** The request says "the old wall kit". The perimeter walls match a rounded rubble style, which looks like the older kit. The mansion's walls are a different, squarer grey stone, so the two sets do not match. I cannot confirm which set is "old" without the request's intent. Mark as a guess.

**Also seen:** The rubble walls at the right edge look like thin, separately placed stacks rather than one continuous run. The wall ends near the bottom right corner look cut off. The ground label is floating over the paving rather than sitting on a road.

**Likely target:** The Inner Yard (11567), since the request concerns the walls and the view is centred on it. Confidence: moderate.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1723.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2245

The same report of the user, already built there and handed over for the bake of 29 December
