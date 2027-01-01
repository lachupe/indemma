---
id: "MAPEDIT.1616"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d5bbf8c0675c223906948b1ca88250dd"
requested_at: "2026-12-29T01:04:42Z"
reporter: "86c4c606"
verification: {"visual": "113524 shows a whole tunnel with floor, walls and ceiling; the hidden crack stays hidden."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "7c9c9544-631c-59f0-8b4a-404938212f80", "Pull", "Ten map edits 1227"]
landed: "8e9e2bf21e34 2027-01-01"
review: {"reviewer": "independent reviewer of the cave and door", "model": "opus", "day": "2027-01-01", "sha": "2a62c2003b6e", "verdict": "land", "check": ["instance_surround_smoke"], "remaining": "a picture from the player's place with the ceiling", "source": "<storage>/topics/town-reports-1231/REVIEW-CAVE-DOOR.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "8e9e2bf21e34 2027-01-01"}
user_word: {"quote": "Screenshots look great. Close the tickets", "day": "2027-01-02", "source": "the user in the map edit session", "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-02"
---

# MAPEDIT.1616 — the cave completely broke down

## Request and captured context

```json
{
  "context": {
    "current_room": "113524",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113524"
  },
  "created_at": "2026-12-29T01:04:42Z",
  "description": "the cave completely broke down",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 115152,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 29.8,
      "looking_down_degrees": 32.1,
      "position": [
        3061.99,
        13.26,
        2643.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d5bbf8c0675c223906948b1ca88250dd",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -199
        ],
        "frame": "space:a-dark-tunnel",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-dark-tunnel",
        "position": [
          218,
          -199,
          0
        ]
      },
      "key": "mume:7222429",
      "map_id": "113524",
      "mmapper_cell": [
        218,
        -199,
        0
      ],
      "name": "A Dark Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:04:49.275Z"
  }
}
```

## What the picture shows

**View:** The camera stands low and to the south-west of the tunnel, looking north-north-east (heading about 30° from north, toward the east side of north), tilted down about 32°. The player is in room 113524, A Dark Tunnel, which is also the viewed room. The description says its only exit is south.

**What is drawn:**
- **Ground:** Brown-orange rock floor, lit unevenly, sloping up toward the centre. It is most visible at the bottom right and lower centre.
- **Walls and ceiling:** Dark grey-brown rock forms a long diagonal wall across the upper centre and a large dark mass on the right. There is no clear rubble or collapsed pile.
- **Props:** Lighter orange-lit rock slabs float in the middle of the view, above the floor, possibly stalagmite or ledge shapes (guess).
- **Figure:** The player's character stands in the centre-left on a teal ring marker.
- **Labels:** "crack" sits to the right of the figure. "Under the Bridge" sits lower centre, with an arrow. It probably names a nearby room not in the context (guess).
- **Other:** The bug-report box is open with the request text.

**What looks wrong against the request:** The request says the cave completely broke down. The walls, ceiling and floor here look intact, and the room text describes a cramped, stable tunnel with stalactites. The "crack" label is the only sign of damage. The collapse, if real, is not shown in these walls.

**Also seen:** Floating orange slabs in the centre, dark tilted wall slabs that may overlap or clip, and a possible gap or dark patch on the floor at the right edge (unclear).

**Likely target:** Room 113524, A Dark Tunnel (mume:7222429), is the only captured room. I am fairly sure of this, because it is the viewed and current room. The "crack" label and the floating slabs are the pieces most likely meant, but I am not sure whether they show the collapse.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- 113524 shows a whole tunnel with floor, walls and ceiling; the hidden crack stays hidden.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1616.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Picture check 2026-12-29

Not seen on main 7faf72b0cd nor on mapedit/last-1229 (pictures v113524, e113524, e113524e of 2026-12-29): floor, walls and roof of the cave are drawn, from above, from the request's direction and from inside. The request's picture has no floor. Cause of that picture not known; to be looked at again in the released build.

## Note 2026-12-29

Checked by Hardening 2026-12-29 21:25: every commit of mapedit/last-1229@7a0509cf91 is contained in integration/bake-1229-1300; waits for that bake's landing and a look.

## Picture check 2026-12-31

Pictures of main 2081f0838b, 2026-12-31 (<storage>/rented/results/main-1231-095617-814095/pics/) m1616, m1616e: floor, walls and roof of the cave are drawn from above and inside. Second release where the fault does not show; the cause of the request's picture stays unknown.

## Picture check 2027-01-01, main 7905a77fa8

Fail. Floor and walls are back; three flat orange triangles float at the south end and a black gap lies beside the passage. In work on mapedit/cave-door-0101.

## Independent review 2027-01-01 · 2a62c2003b6e · independent reviewer of the cave and door

- reviewer: independent reviewer of the cave and door
- model: opus
- day: 2027-01-01
- sha: 2a62c2003b6e
- verdict: land
- check: instance_surround_smoke
- remaining: a picture from the player's place with the ceiling
- source: <storage>/topics/town-reports-1231/REVIEW-CAVE-DOOR.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-02

> Screenshots look great. Close the tickets

Source: the user in the map edit session. Recorded by 2e348d3e-1bd7-53f9-a43e-a98404ee970d.
