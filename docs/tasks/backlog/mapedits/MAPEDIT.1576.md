---
id: "MAPEDIT.1576"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "453e13d2b7d0ad25bc412ec3b2bdc314"
requested_at: "2026-12-27T12:19:01Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
closed: "2026-12-27"
superseded_by: "FIX.2068"
---

# MAPEDIT.1576 — campfile created by a player is not seen in the room

## Request and captured context

```json
{
  "context": {
    "current_room": "515",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "515"
  },
  "created_at": "2026-12-27T12:19:01Z",
  "description": "campfile created by a player is not seen in the room",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 176344,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        93,
        58.79,
        190.65
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "453e13d2b7d0ad25bc412ec3b2bdc314",
  "rooms": [
    {
      "authored": {
        "centre": [
          32,
          -46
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
          32,
          -46,
          9.34782600402832
        ]
      },
      "key": "mume:6672523",
      "map_id": "515",
      "mmapper_cell": [
        32,
        -46,
        0
      ],
      "name": "Foothills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T12:19:08.833Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of the room and looks north (heading 0), tilted down about 46° at a height of about 59 units. Its field of view is 40°. The viewed and current room is 515, Foothills (mmapper cell 32, -46, 0). Kwarin and the mule are in this room, so the view covers it.

**What is drawn:**
- **Ground:** green grassy hills across the whole picture, with darker grass in the foreground.
- **Left (west, far):** a tall, dark, rough cliff face running up the left edge.
- **Centre (north, far):** large pale grey and brown boulders and rock spires, the biggest one in the middle distance.
- **Right (east):** a grey cobbled stone wall or rubble bank on the right edge, with a dark green tree mass above it.
- **Figures:** a brown mule with a cyan selection ring at centre-left, mid-distance. Kwarin, with a cyan ring, stands in the foreground near the bottom centre. A saddled mountain mule with the label "Mountain mule" stands to the right.
- **Props:** small dark rocks near Kwarin and in the lower left and lower centre.
- **Labels:** "Kwarin" above his head and "Mountain mule" beside the right-hand mule.

**What looks wrong against the request:**
- The request says a campfire created by a player is not seen in the room. The log reports "Kwarin finishes gathering the wood into a pile and sets it on fire. A warm fire lights the place," but no fire, flames, woodpile or smoke is drawn near Kwarin. The only object near him is a small dark rock cluster to his right, which may be the wood pile but is not clearly a fire.
- **Also seen:** the status line lists "Missing: mined marble cliff north · smoke light northeast". The northern marble cliff and the northeast smoke are not drawn, which fits the room's missing-feature list.

**Likely target:** room 515, Foothills (high confidence). The request text is "campfile" in the JSON and "mpfile" in the box, most likely a typo for "campfire", and I read it that way.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

Session log, 2026-12-27 (Live session bugs): Cause (from code and log, not yet tried): MUME lists the fire (13:19:04, line 7137, room 515; also 13:09:54, line 3542, room 86: "A small campfire burns here, its low flames giving off only a little light."). data/items/room_objects.json calls that line a fixture, so FixedObjects keeps it out of the things lying on the ground, on the ground that the map builds it as a prop. Neither room has a campfire on the map, so nobody draws it. Fix in the client, not the map: a fixture MUME lists that the built room does not have is drawn while it is listed. The lines "embers barely giving off any light" and "ready to be lit" are features in the same list. Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1576.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-27 by FIX.2068

the same request filed twice; the client fix is FIX.2068, being worked on
