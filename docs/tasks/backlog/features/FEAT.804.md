---
id: "FEAT.804"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1553"]
owner: "unassigned"
request_id: "7d9c3d417fa503d72592d4f067c26cda"
requested_at: "2026-12-26T21:56:25Z"
verification: {"test": "a click on riding runs dismount"}
topic_plan: "self"
fast_check: "tests/posture_controls_smoke.gd"
deep_check: "none: HUD only"
implementers: ["bd34376f-9138-4d59-857f-67178cc28fe1", "riding and posture"]
landed: "e3f2c1040653 2026-12-27"
landed_work: "4f5011bc0bbc"
review: {"reviewer": "Opus subagent (indemma-reviewer)", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "4f5011bc0bbc", "verdict": "land", "check": ["posture_controls_smoke"], "source": "subagent report, riding and posture session, 2026-12-27: LAND holds at 4f5011bc0b", "topic": {}, "recorded_by": "bd34376f-9138-4d59-857f-67178cc28fe1", "landed": "e3f2c1040653 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.804 — clicking on ride should dismount. for example right click dismounts

## Request and captured context

```json
{
  "context": {
    "current_room": "123249",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123249"
  },
  "created_at": "2026-12-26T21:56:25Z",
  "description": "clicking on ride should dismount. for example right click dismounts",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 113816,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1360.18,
        17.49,
        285.25
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7d9c3d417fa503d72592d4f067c26cda",
  "rooms": [
    {
      "authored": {
        "centre": [
          111,
          -52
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
          -52,
          0
        ]
      },
      "key": "mume:11104673",
      "map_id": "123249",
      "mmapper_cell": [
        111,
        -52,
        0
      ],
      "name": "Tower Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:56:33.035Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° down, at a height of about 17 units, roughly over the Tower Hills room (map id 123249). The player's figure stands near the centre-bottom of the view, with a cyan ring on the ground at its feet.

**What is drawn:**
- **Ground:** Olive-brown earth forms a winding goat trail running north-south down the middle of the view, with the trail narrowing toward the far (north) end. Grass in dull and bright greens covers both sides.
- **Props:** Large grey boulders sit along both sides of the trail, the biggest on the right (east) and in the upper left. Two small dark rounded stones lie right of centre, mid-distance. Dark shrubs and trees edge the left (west) and upper right.
- **Figures:** The player's character, Bimbarin, is near centre-bottom, with a dark horse-like shape behind or beside it. Its shape is hard to read in the render.
- **UI:** The top-left panel shows the room name "Tower Hills" and its description, with exits north and south. The top-right minimap shows the trail. The chat log reports that Gandalf rode south and that "You stop riding a horse of the Rohirrim."

**What looks wrong against the request:**
- The request concerns the ride control. Clicking "ride" should dismount, and a right click should also dismount. No "ride" button or ride control is visible in the picture. The bottom hotbar shows only Kill, Open, Close, Unlock and Lock, so the picture does not show where that control would be.
- The status line reads "standing" and the chat says the player has already stopped riding. The picture therefore does not show a mounted player, so the dismount state cannot be checked visually.

**Also seen:** No broken geometry is clearly visible. The boulders overlap the trail edges in places, which is normal for this terrain.

**Likely target:** The request is about client UI behaviour, not the map. The only captured room is Tower Hills (id 123249, the viewed and current room). I am fairly sure of this, though the request text is truncated in the input box.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- While the state word reads riding, a left or a right click on it runs `dismount`; no menu opens.
- A small mark and a tooltip say the word can be clicked.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1553.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

- tests/posture_controls_smoke.gd: a left and a right click on riding run `dismount`.

## Independent review 2026-12-27 · 4f5011bc0bbc · Opus subagent (indemma-reviewer)

- reviewer: Opus subagent (indemma-reviewer)
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4f5011bc0bbc
- verdict: land
- check: posture_controls_smoke
- source: subagent report, riding and posture session, 2026-12-27: LAND holds at 4f5011bc0b
- recorded_by: bd34376f-9138-4d59-857f-67178cc28fe1

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
