---
id: "MAPEDIT.1568"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
request_id: "1a4aca670fedc3cbb0499488df010bf3"
requested_at: "2026-12-27T00:19:18Z"
verification: {"visual": "8020 vineyard north versus up and down"}
topic_plan: "self"
fast_check: "Compare room text, exits and hand placements for 8020 vineyard north versus up and down"
deep_check: "Inspect both directions of 8020 vineyard north versus up and down against the combined layout"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "in-progress"
branch: "integration/rivendell-finish-1227"
worktree: "mume3d-rivendell-finish-1227"
stage_note: "Investigate remaining routes against room descriptions and nb3. Separate from the pending descent and guild landing."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rivendell-finish-1227", "branch": "integration/rivendell-finish-1227", "started": "2026-12-27T08:21:14Z"}
---

# MAPEDIT.1568 — This north and up/down exits need a better solution, up sould lead higher, not behind the door. nort

## Request and captured context

```json
{
  "context": {
    "current_room": "8020",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8020"
  },
  "created_at": "2026-12-27T00:19:18Z",
  "description": "This north and up/down exits need a better solution, up sould lead higher, not behind the door. north should be different, not sure how",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 157782,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 21.4,
      "looking_down_degrees": 52.7,
      "position": [
        5944.92,
        19.28,
        -139.16
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1a4aca670fedc3cbb0499488df010bf3",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -26.75
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          3.5
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -27,
          -1.93206524848938
        ]
      },
      "key": "mume:14818248",
      "map_id": "8020",
      "mmapper_cell": [
        403,
        -26,
        0
      ],
      "name": "Vineyards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:19:25.277Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-southwest of the viewed room, Vineyards (map id 8020), and looks north-northeast (heading about 21°). It is high and tilted steeply down (about 53°). The player's marker and the "Steep Path through the Vineyards" label sit at the bottom centre, on the path below the gate.

**What is drawn:**
- **Ground:** olive-green grass with brown dirt patches. A dark dirt track runs up the left side.
- **Wooden palisade:** a long dark-brown wooden wall crosses the centre diagonally, from lower-left to upper-right. At its centre is a large dark wooden gate with grey planked panels, which is the north exit, drawn as a closed door (the overlay shows it bracketed as [north]).
- **Stone wall:** a pale grey-white wall with crenellated tops runs along the upper right and continues down the right side. A pale stone slab or edge sits at lower-left.
- **Vegetation:** bushes and trees fill the lower right and the area beside the gate.
- **Labels:** "Steep Path through the Vineyards" floats over the player.

**What looks wrong against the request:**
- The "up" exit should lead higher, but the picture shows no stairs, ramp or raised path. The only tall structure is the gate and palisade in front of the player, so "up" appears to land behind the door.
- The north exit is a plain closed door in the palisade. The request wants it to differ from the other exits, and nothing in the picture marks it as special.
- The overlay lists "Missing: terraces walkway cottage", so the expected terrace and walkway pieces are absent.

**Also seen:** the gate panels look slightly overlapped by the palisade wall, and the exits are drawn with bracketed doors.

**Likely target:** room 8020 (Vineyards), which is both the current and viewed room. Confidence is high for the room and moderate for the north and up exits, since the picture shows no explicit up-stair piece.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From the vineyards in 8020 the upper route must visibly gain height, with the return matching it.
- Distinguish north from the vertical exits without a misleading door or lost exit.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1568.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related evidence · 27 December 2026

FEAT.763 matched the lane heights. Recheck the separate north and vertical exits. FIX.1990 covers stretched-room arrivals.

## Note 2026-12-27

8020 north and 101335 south home doors align with the open steep path. The current door placement discards lateral offsets. Keep uphill and downhill clear and preserve both homes. See storage/topics/feat-633/rivendell-finish-1227/vineyard.md.

## Note 2026-12-27

Pushed integration/rivendell-routes-1227 @ 601dc5a9ff. The two exterior gates stand 5 m either side of the open climb, indoor returns centred. Only two qualifying doors in the solved map. 308 focused tests passed. Two reviews passed. Await package schedule and actual game checks.

## Note 2026-12-27

User 27 Dec: “THe exit north was a door, but it should be some small house.” Keep up visibly continuous and north a distinct timber cottage as in 95144.

## Note 2026-12-27

integration/rivendell-routes-1227 @ 4f87647172 includes timber cottage, grapevines, small pointed window, slate roof and working north gate 5 m west of centre. Two static reviews cleared. Verify 8020 N and 101335 S closed, open and direct climb once baked.

## Note 2026-12-28

NB5 walk, storage/topics/rivendell-final-1228/checks/04-vineyard.png and 05-climb.png. A small house now marks the north way, separate from the path up. Direct return is visible. Need open-door and overhead checks.
