---
id: "FIX.1960"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1552"]
owner: "unassigned"
request_id: "36199b8d34623ed1fdfcadd938419fcb"
requested_at: "2026-12-26T21:55:14Z"
verification: {"test": "ridden by Gandalf and you seats both"}
topic_plan: "self"
fast_check: "tests/riding_smoke.gd"
deep_check: "live ride behind, by the user"
implementers: ["bd34376f-9138-4d59-857f-67178cc28fe1", "riding and posture"]
landed: "e3f2c1040653 2026-12-27"
landed_work: "4f5011bc0bbc"
review: {"reviewer": "Opus subagent (indemma-reviewer)", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "4f5011bc0bbc", "verdict": "land", "check": ["riding_smoke"], "source": "subagent report, riding and posture session, 2026-12-27: LAND holds at 4f5011bc0b", "topic": {}, "recorded_by": "bd34376f-9138-4d59-857f-67178cc28fe1", "landed": "e3f2c1040653 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1960 — backriding is not shown

## Request and captured context

```json
{
  "context": {
    "current_room": "123247",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123247"
  },
  "created_at": "2026-12-26T21:55:14Z",
  "description": "backriding is not shown",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 139818,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1360.25,
        21.39,
        257.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "36199b8d34623ed1fdfcadd938419fcb",
  "rooms": [
    {
      "authored": {
        "centre": [
          111,
          -50
        ],
        "frame": "space:the-tower-hills",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          111,
          -50,
          0
        ]
      },
      "key": "mume:14128648",
      "map_id": "123247",
      "mmapper_cell": [
        111,
        -50,
        0
      ],
      "name": "Brush-covered Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:55:21.116Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° down, with a 40° field of view. It stands high above the valley, centred over the player's room, Brush-covered Valley (map id 123247). The player is viewing this room, which is also the current room.

**What is drawn:**
- **Centre, bottom:** A horse of the Rohirrim with a teal selection ring under it. Two labels sit above it: "Horse of the Rohirrim" and "Gandalf". Gandalf is the only rider shown. No second figure is seated behind him.
- **South of the horse, on the trail:** Several dark, shaggy figures in a line, labelled "Large black warg" (three visible). They are on the dirt path leading south.
- **Ground:** Dark olive grass with a paler dirt trail running north-south through the middle of the view.
- **Edges:** Large grey-brown boulders and rock outcrops line both sides, rising to form the valley walls. Some have pale patches. Trees sit at the top edge, far north.
- **No walls, doors, stairs or buildings** appear in the valley.
- **Overlay:** The text panel and minimap are UI, not scene.

**What looks wrong against the request ("backriding is not shown"):**
- The rider seat behind Gandalf on the horse is empty. Bimbarin, who is riding behind Gandalf per the chat ("Ride behind me, master Bimbarin"), is not drawn on the mount. The player's own character does not appear as a second rider. It should show a second figure seated behind Gandalf on the same horse.
- Also seen: the figures south are dark and hard to tell apart, and the horse label has no rider label, so the rider seat is not visible at all.

**Likely target:** Brush-covered Valley (map id 123247). I am highly confident, since it is the only captured room and the viewed room. The fault concerns the mounted-figure rendering, not the room geometry, which is a guess.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- MUME's line "A horse of the Rohirrim is standing here, ridden by Gandalf and you." seats both: the driver in the saddle and the player behind, on the same mount.
- The player is carried with the mount into the next room, the driver still in front.
- Getting off leaves the driver on the mount.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1552.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

- tests/riding_smoke.gd: the pillion case on MUME's own line, a step, and the dismount.

## Independent review 2026-12-27 · 4f5011bc0bbc · Opus subagent (indemma-reviewer)

- reviewer: Opus subagent (indemma-reviewer)
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4f5011bc0bbc
- verdict: land
- check: riding_smoke
- source: subagent report, riding and posture session, 2026-12-27: LAND holds at 4f5011bc0b
- recorded_by: bd34376f-9138-4d59-857f-67178cc28fe1

## Asked again 2026-12-27

The user, in game (request 059c22ac01447ee19654ad64e7a25260, room 87): "i am backriding, but it is not shown". The lines
there read "Kwarin and you leave west riding a mountain mule." The fix waits to land on
`claude/feat-riding-posture-1551-1553-94ad54`. Picture: `<keep>/finds/request-pictures/059c22ac01447ee19654ad64e7a25260.webp`.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
