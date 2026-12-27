---
id: "MAPEDIT.1566"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit Rivendell"
request_id: "52ab8ce022500eaee8ca29870426d295"
requested_at: "2026-12-27T00:12:17Z"
follows: "MAPEDIT.1367"
verification: {"visual": "High Moors paths and conditional seek entry at 7491"}
topic_plan: "self"
fast_check: "Compare room text, exits and hand placements for High Moors paths and conditional seek entry at 7491"
deep_check: "Inspect both directions of High Moors paths and conditional seek entry at 7491 against the combined layout"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
stage: "in-progress"
branch: "integration/rivendell-finish-1227"
worktree: "mume3d-rivendell-finish-1227"
stage_note: "Investigate remaining routes against room descriptions and nb3. Separate from the pending descent and guild landing."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House kit Rivendell", "machine": "archalpha", "worktree": "mume3d-rivendell-finish-1227", "branch": "integration/rivendell-finish-1227", "started": "2026-12-27T08:21:14Z"}
---

# MAPEDIT.1566 — This is not correct, not quite. North leads to another High moors room, W N as well. In any of this 

## Request and captured context

```json
{
  "context": {
    "current_room": "7491",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7491"
  },
  "created_at": "2026-12-27T00:12:17Z",
  "description": "This is not correct, not quite. North leads to another High moors room, W N as well. In any of this rooms your can \"seek rivendell\" and it leads yout inside, if you are allowed to",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 248096,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 354.3,
      "looking_down_degrees": 69,
      "position": [
        5779.29,
        107.25,
        717.72
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "52ab8ce022500eaee8ca29870426d295",
  "rooms": [
    {
      "authored": {
        "centre": [
          387,
          -78
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          387,
          -78,
          4.47690200805664
        ]
      },
      "key": "mume:7711490",
      "map_id": "7491",
      "mmapper_cell": [
        387,
        -78,
        0
      ],
      "name": "High Moors"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:12:26.134Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading about 354°) from high above, tilted down about 69° and at a 40° field of view. The viewed room is High Moors (map id 7491), which the client reports as the current and viewed room. It is probably the open heather tile near the small blue marker at the centre-bottom of the picture (a guess).

**2. What is drawn:**
- **Ground:** Tan-brown heather with scattered green bushes. A pale-grey footpath runs north-south down the left-centre, and a sandy track curves on the right.
- **North (far):** A wide river of blue-green water runs east-west across the upper half. A waterfall falls at the top right, and grey rock cliffs line the far banks.
- **North bank, centre:** A pale multi-tier building with a green-tinted roof stands on a wooden deck. A wooden stairway or jetty runs from it down to the water's edge. The label "Rivendell" sits above the building.
- **Props:** Pale grey and tan boulders are scattered across the middle and left. Bushes and small trees dot the right side.
- **Walls, doors, stairs in the viewed room:** None are visible. No figures are drawn.
- **Minimap (top right):** Shows the wider area with the current position marker.

**3. What looks wrong against the request:**
- The request says North should lead to another High Moors room. In the picture the north side of the viewed room is the river, with Rivendell across it, not a heather tile. The description panel also lists "thicket north" as missing.
- The request wants "seek rivendell" from High Moors rooms to enter Rivendell. The picture does not show that entrance; Rivendell appears only as a distant, separate-looking building across water.
- Also seen: the Rivendell deck and stairway appear to sit over the water, which may be a placement or elevation problem (a guess).

**4. Likely target:** High Moors, map id 7491 (high confidence). The request most likely concerns its north exit and the missing link to Rivendell. I am moderately sure of this. I cannot confirm the neighbouring High Moors room ids from the context given.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- From 7491 preserve the High Moors paths north and west then north. Distinguish the conditional seek route from ordinary walking.
- Check the entry to the valley from all stated moor rooms without implying access is unconditional.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1566.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Related evidence · 27 December 2026

Carries the exterior view from MAPEDIT.1367. Preserve its valley and bridge checks alongside the High Moors and seek behaviour. FIX.1995 tracks the full-size Bruinen crossing.

## Note 2026-12-27

The seed map diverts 7491 north, 7492 north and 7488 west to the valley. The 7492 north link is also its instance anchor. Separate conditional seek entry from compass movement and verify allowed destinations before changing the seed. See storage/topics/feat-633/rivendell-finish-1227/moors.md.

## Note 2026-12-27

The MUME wiki https://docs.mume.org/wiki/pages/Seek confirms conditional admission. A historical transcript https://sites.google.com/site/greyc4t/home/welcome-to-mume records seek imladris reaching On a Huge Outcrop of Rock (8026) from a High Moors room with four exits. It does not identify that room by server ID. No proof this is the destination at 7491 or 7492. Online position must continue to be driven by MMapper.Map.Position. Avoid hard-coding entry into 7996 or 17786.
