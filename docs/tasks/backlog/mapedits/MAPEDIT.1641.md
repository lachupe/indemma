---
id: "MAPEDIT.1641"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d7da48428bef72c26bb8a2dfce160c89"
requested_at: "2026-12-29T14:11:07Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In room 117664 every window belongs to a house body with something behind it, or the false front is gone"}
topic_plan: "self"
fast_check: "test_side_stretch.py"
deep_check: "picture of the reported view on the new bake"
landed: "42f7335ac9fa 2026-12-30"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "Mapedit and small map fixes", "hardening-swarm"]
user_word: {"quote": "Yes", "day": "2026-12-30", "source": "answer in the session Mapedit and small map fixes to: Can I close the false house front in Bree (MAPEDIT.1641) as fixed?", "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2026-12-30"
---

# MAPEDIT.1641 — this window has nothing behind it, no house of anything

## Request and captured context

```json
{
  "context": {
    "current_room": "117664",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117664"
  },
  "created_at": "2026-12-29T14:11:07Z",
  "description": "this window has nothing behind it, no house of anything",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 118698,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 321.6,
      "looking_down_degrees": -8.5,
      "position": [
        3444,
        8.05,
        1168
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d7da48428bef72c26bb8a2dfce160c89",
  "rooms": [
    {
      "authored": {
        "centre": [
          241.25,
          -108
        ],
        "frame": "space:bree",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -108,
          1.41304349899292
        ]
      },
      "key": "mume:4035729",
      "map_id": "117664",
      "mmapper_cell": [
        241,
        -108,
        0
      ],
      "name": "Hill Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T14:11:13.064Z"
  }
}
```

## What the picture shows

**View:** The camera stands in Hill Road (map id 117664), the viewed and current room, at about 8 units high. It looks northwest (heading 321.6°, north is up on the map) and tilts down about 8.5°, with a 72° field of view. The room description says the Prancing Pony lies east, so the building in front is to the northwest.

**What is drawn:**
- **Centre:** a large timber-framed house with dark wooden boarding, cream half-timbering and a steep dark roof. Its front has a window with green shutters, and the glass is dark, as if nothing is behind it.
- **Left:** a second half-timbered gable and roof, with a dark gap at its base.
- **Right:** another timbered wall and roof edge, lit at the base.
- **Ground:** pale packed earth and gravel road, with a low stone kerb or wall in the foreground.
- **Props:** a small campfire with a flame on the left of centre, and a stone block or rock edge at the lower right.
- **Sky:** dark night sky with stars, and a few stray dark shapes near the top right.
- **Labels:** a "Tree" label sits over the centre of the view, on the house front.
- **Overlay:** a bug-report text box is drawn across the lower middle of the screen.

**What looks wrong against the request:** The request says the window has nothing behind it and no house. In the centre house front, the window with green shutters appears to be a flat facade opening with a dark interior, so it looks like the window is set into a wall with no room behind. It should be a plain window opening, or be removed, as the request implies. This is a guess from a dark, low-detail view.

**Also seen:** The house behind the centre front is a solid block, and the fire and stone kerb look reasonable. I cannot confirm any gaps or floating pieces.

**Likely target:** Hill Road (117664, key mume:4035729), with the centre timber-framed house as the piece the request points at. Confidence is moderate, since the Hill Road description mentions a door set between two windows in a hillside to the west, which may be the window meant instead.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In room 117664 every window belongs to a house body with something behind it, or the false front is gone

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1641.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Hardening, from the picture (the machine reading above misses it): seen from Hill Road looking north-west, a boarded front with a shuttered window stands as a thin strip; past its right end there is open slope and no house body behind it. The user's words: "this window has nothing behind it, no house of anything". Not checked in the bake which room or side owns the front.

## Independent review 2026-12-29 · a9085d8c5e98 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: a9085d8c5e98
- verdict: land
- check: test_side_stretch.py
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-houses.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-30: failed

The landing ba3f8c9c9bf9 names it in a `Fixes:` trailer, but its rooms (117664) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1641): an unchanged room cannot pass, so it is open again.

## Note 2026-12-30

Picture of 2026-12-30 (main 595e56391a, storage/topics/mapfix-1230/shots/MAPEDIT.1641/117664-player.png): at the reported camera the window sits in a whole timber house with roof and side walls; no front stands alone. The baked side between 117665 and 117669 holds only plants now. verify_tickets.py refuses the pass because room 117664 itself did not change (its neighbour did), so it waits at shots for the user's word.

## Closed by the user, 2026-12-30

> Yes

Source: answer in the session Mapedit and small map fixes to: Can I close the false house front in Bree (MAPEDIT.1641) as fixed?. Recorded by 2e348d3e-1bd7-53f9-a43e-a98404ee970d.
