---
id: "MAPEDIT.1258"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "92a08bb1e0088e5fc9bddd2709fb97a4"
requested_at: "2026-11-28T00:23:54Z"
closed: "2026-12-02"
---

# MAPEDIT.1258 — why is there something like a slab to the east? the exit should be more or less free

## Request and captured context

```json
{
  "context": {
    "current_room": "118877",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118877"
  },
  "created_at": "2026-11-28T00:23:54Z",
  "description": "why is there something like a slab to the east? the exit should be more or less free",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 184098,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 62.5,
      "looking_down_degrees": 43.4,
      "position": [
        5562.26,
        18,
        1316.56
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "92a08bb1e0088e5fc9bddd2709fb97a4",
  "rooms": [
    {
      "authored": {
        "centre": [
          374,
          -117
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
          374,
          -117,
          1.78626024723053
        ]
      },
      "key": "mume:12171011",
      "map_id": "118877",
      "mmapper_cell": [
        374,
        -117,
        0
      ],
      "name": "Cleft in the Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:24:02.055Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the scene and looks north-east (heading 62.5°, between north and east), tilted about 43° down, at height 18. The viewed room is 118877 "Cleft in the Hills" (map id 118877). The player figure stands on open ground near the centre, with a cyan ring under its feet marking the selected position.

**What is drawn:**
- **Ground:** pale grey-beige dirt with darker mottled patches across the whole lower half.
- **Far north / top centre:** a dark cave or tunnel mouth cut into a striped orange-brown rock wall. A flat dark grey slab, about knee height, lies across the base of the opening.
- **Right / east:** a large dark grey rock mass with a shadowed hollow at its base, and dense dark green foliage along the right edge.
- **Lower right, near camera:** a large orange-brown wooden beam or log slanting from the bottom edge toward the foliage, with leaf debris at its end.
- **Left / west:** grey boulders with mossy yellow-green patches, a low wooden fence of posts and rails, and grass tufts.
- **Scattered:** small stones, one dark grey block at the bottom left, and a few small stones near the centre.
- **Labels:** none visible.

**What looks wrong against the request:** The request says the slab is to the east and the exit should be free. The dark slab in the picture sits at the base of the cave mouth, up and to the north-east of the player, not directly east. It is only a guess that this is the object the player means. The orange beam in the lower right is the nearest large object on the east side and may be what blocks the way. Whether either should be removed cannot be judged from the picture alone.

**Also seen:** The cave-mouth wall pieces and the slab look like they overlap and clip where they meet. The orange beam appears to cut into the dark rock with no clear base. Foliage debris floats loose at the beam's end.

**Likely target:** Room 118877 "Cleft in the Hills", the viewed and current room. I am fairly sure of the room, since it is the only captured room. I am less sure which piece is the slab: the cave-base slab is my best guess (moderate confidence), with the lower-right beam as the alternative.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The slab is still there: a tall orange-brown cut earth wall runs the length of the room's east edge (118877-close, 118877-play-east). The way east is also not 'more or less free': it ends at a square boxed liner with straight sides and a sill (118877-side-east).

Look at: 118877 east side: the tall earth slab along the east edge and the boxed mouth beyond it

Pictures:
- <storage>/tmp/shots-s1128c/MAPEDIT.1258/118877-play-east.png
- <storage>/tmp/shots-s1128c/MAPEDIT.1258/118877-side-east.png
- <storage>/tmp/shots-s1128c/MAPEDIT.1258/118877-overview.png
- <storage>/tmp/shots-s1128c/MAPEDIT.1258/118877-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Verified 2026-11-28 failed (e15a03106): the tall orange-brown cut earth slab still runs along 118877's east edge and the way ends in a boxed liner; same mouth as FIX.548. Owner: caves (cave mouths, FIX.548). Table: docs/tasks/triage-stale-1130.md.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1258.webp (the player's view when asking; kept for the verifier and the user, FIX.791)
