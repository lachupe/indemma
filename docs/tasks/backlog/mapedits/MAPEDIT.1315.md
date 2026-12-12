---
id: "MAPEDIT.1315"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4c83cf54259ec69f658063f302fee7da"
requested_at: "2026-11-28T12:18:41Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1315 — whats up with the icon to the east?

## Request and captured context

```json
{
  "context": {
    "current_room": "10332",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "10332"
  },
  "created_at": "2026-11-28T12:18:41Z",
  "description": "whats up with the icon to the east?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 241230,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 357.9,
      "looking_down_degrees": 38.4,
      "position": [
        7684.57,
        44.09,
        123.03
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "4c83cf54259ec69f658063f302fee7da",
  "rooms": [
    {
      "authored": {
        "centre": [
          506,
          -40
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
          506,
          -40,
          2.01086950302124
        ]
      },
      "key": "mume:10863898",
      "map_id": "10332",
      "mmapper_cell": [
        506,
        -40,
        0
      ],
      "name": "Birch Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:18:48.506Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading about 358°, so north is up on the map) and tilts down about 38°. It hangs well above the ground, and the player's marker, a small red figure with a cyan ring, stands near the centre-left of the frame. The viewed room is Birch Gate (map id 10332), the current room. The captured position does not obviously match the room's display position, so I can't confirm from the numbers alone which tile the marker sits on.

**What is drawn:**
- **Ground:** Olive-green to grey-brown terrain with pale grid lines marking tile borders. Patches of darker dry earth lie in the middle-left and the right-centre.
- **Near centre, east of the player marker:** A narrow orange-tipped upright post stands by a tree cluster (around x 830, y 430–460), and a column of small trees runs north-south beside it.
- **East, mid-ground:** A small hut with a brown slanted roof and a grey rounded stone beside it.
- **East, far right:** A short grey upright stone or stump.
- **Far north:** A fenced strip with a low rail, and a field of crops in the north-east.
- **South-east:** A large fenced crop field.
- **Upper left:** A tall dark stone tower with a brown cap.
- **Lower left:** A dark rock outcrop with bushes around it.
- **Scattered:** Trees, bushes, dark boulders and yellow-green flowers across the ground. No walls, doors or water are visible.

**What looks wrong against the request:** The request asks about the icon to the east. The most likely candidate is the orange-tipped post beside the trees, east of the player marker (also seen: it looks like a sign or marker standing on open ground). It is only a guess which one is meant. The hut and the grey stone next to it are also possible.

**Also seen:** The grey stone beside the hut appears to overlap the hut's wall. The tree cluster is drawn over the ground without visible base shadows.

**Which room:** Birch Gate (10332) is the only captured room, and it is the viewed and current room. I am moderately sure the request concerns this room's east side. I am unsure which east object is the "icon", so the post is a guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> same, FABLE LIST

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1315.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 10332 "Birch Gate" (the Northern Anduin Vale, FIELD, data/map/rooms/010.txt): east exit (HIDDEN + DOOR) to 10358 Country Courtyard through "a simple trellised gate".
- data/overlays/layout_hand.json space:country-courtyard (MAPEDIT.1025): the courtyard, River Stone Circles 10359, Lush Garden 10363, Golden Wheat Fields 10362, Woodman's Hut 10360 and Crawl Space 22635 are one instance, "its way in from Birch Gate 10332 east". The world draws such a place as a marker for its way in.
- So the marker east of the gate is the instance entrance. This is inferred from data; the intake picture's orange post is a guess and I did not see it in a capture.
