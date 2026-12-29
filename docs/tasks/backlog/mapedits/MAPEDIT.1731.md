---
id: "MAPEDIT.1731"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0523240116a176b786d460ce3dfd3c15"
requested_at: "2026-12-29T01:10:08Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported view shows the acceptance line met"}
topic_plan: "self"
fast_check: "the module of the changed bake step or data file"
deep_check: "picture of the reported view on the new bake"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
user_word: {"quote": "Close all this tickets", "day": "2026-12-29", "source": "Hardening session, answering the list of six", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# MAPEDIT.1731 — exit north is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "119733",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119733"
  },
  "created_at": "2026-12-29T01:10:08Z",
  "description": "exit north is missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 272854,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.7,
      "looking_down_degrees": 34.1,
      "position": [
        3022.45,
        13.14,
        -349.77
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0523240116a176b786d460ce3dfd3c15",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.6875,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.375,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          215,
          -12,
          0
        ]
      },
      "key": "mume:15798492",
      "map_id": "119733",
      "mmapper_cell": [
        214,
        -12,
        0
      ],
      "name": "Tranquil Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:10:13.592Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks almost due north (heading 352.7°), tilted about 34° down, at a height of roughly 13 units. The viewed and current room is Tranquil Garden (map id 119733). A figure with a cyan selection ring stands near the lower centre, so the player is most likely in this room.

**What is drawn:**
- **Ground:** Grey-beige cobblestone paving covers most of the floor. A line of large stacked cylindrical drums, with yellowish stained tops, runs diagonally from the bottom centre toward the middle of the view, like a low barrier or row of props.
- **Left and far left:** A tall dark grey stone wall runs diagonally. A strip of green grass lies along its base at lower left.
- **Far (north):** A white plastered building wall with a wooden double door in a brown frame sits in the upper middle. A water stream falls down a pale wall or ledge at upper centre into a small blue pool at the base.
- **Centre-north:** A dark square grate or manhole sits in the paving, with a yellow "↑" arrow on it. Cyan text above it reads "rustedgrate".
- **Overlay:** The description and "Exits: [east]" appear at top left. The minimap is at top right.

**What looks wrong against the request ("exit north is missing"):**
- The room's exit line lists only east, so the north exit is absent from the room data. The north side of the view is the building wall with its door, which is not a listed exit.
- The "↑" arrow on the grate is near the north side. It may be standing in for an exit or a marker, which would be wrong if the north exit should be a passage.
- Also seen: the drum row looks like a stacked prop that could hide a gap or overlap in the paving, but this is hard to confirm from the picture.

**Likely target:** Tranquil Garden (119733), high confidence for the room. The missing north link is most likely at the north wall or the grate near it (medium confidence). The north neighbour room is not in the captured context, so it cannot be named.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The north exit of the reported room is seen and can be walked

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1731.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Closed on the user's word, 2026-12-29: the garden's north wall stays; the map gives 119733 an exit east only.

## Closed by the user, 2026-12-29

> Close all this tickets

Source: Hardening session, answering the list of six. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.
