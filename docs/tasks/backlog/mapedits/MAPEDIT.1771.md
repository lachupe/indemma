---
id: "MAPEDIT.1771"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "db5c6ea1a7be263e5e772d0c08072f70"
requested_at: "2026-12-29T19:43:15Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Open the picker without pointing at a cell"}
topic_plan: "self"
fast_check: "emote_picker_smoke"
deep_check: "emote_picker_smoke"
landed: "19bdf8cc6496 2026-12-30"
landed_work: "81492117f3b2"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["emote_picker_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "19bdf8cc6496 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "19bdf8cc6496 2026-12-30", "scope": "0db6476d73153a4dd0611da578cdb7450c3e6d7a0faf3454186a6b280264efb4", "cameras": ["117079|3488:10.88:1188.66:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1771/a2b36fd61f1655ccb4e9eee1bd82a5de82989a74643912a2e8b6284e2020aef5-2026-12-31-117079-player.png", "<keep>/finds/after-pictures/MAPEDIT.1771/e314ea87825ffda17c15ea47cba3b50ecd79afa32b753c8fe376f6611ee551b0-2026-12-31-117079-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1771/84e3b3f279ede58dbbc60608b354cddc22628ebe3561bfb866b039a6b138058b-2026-12-31-picker-nothing-pointed-at.png"], "condition": "Open the picker without pointing at a cell", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: the picker with nothing pointed at has an empty lower left corner, no 'beckon' (picker-nothing-pointed-at)"}
closed: "2026-12-31"
---

# MAPEDIT.1771 — why is there "beckon" in the lower left corner of the smiley selector?

## Request and captured context

```json
{
  "context": {
    "current_room": "117079",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117079"
  },
  "created_at": "2026-12-29T19:43:15Z",
  "description": "why is there \"beckon\" in the lower left corner of the smiley selector?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 85892,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3488,
        10.88,
        1188.66
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "db5c6ea1a7be263e5e772d0c08072f70",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -109
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -109,
          0.5
        ]
      },
      "key": "mume:11103264",
      "map_id": "117079",
      "mmapper_cell": [
        244,
        -109,
        0
      ],
      "name": "Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T19:43:21.989Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the Prancing Pony Inn (room 117079), facing north (heading 0) and tilted about 46° downward, at a height of roughly 11 units. The player's character, Idwar, stands near the centre of the view, ringed by a cyan selection circle.

**What is drawn:**
- **Ground:** Warm brown wooden floor tiles covering the whole room.
- **North (far):** A pale plaster or stone wall with dark wooden beams and posts. A wide staircase with a wooden railing rises up the centre of this wall.
- **East (right):** A dark wooden staircase or bench-like structure with railings near the right edge.
- **West (left):** A dark wooden post or beam at the left edge. Dark wooden wainscoting runs along the lower walls.
- **Overlays:** The room name "Prancing Pony Inn", with exits north, south and west, sits top left. A minimap is top right. The chat log shows "Position tracked by MMapper (no room id)" lines. In the centre, an open "bug report" box holds the text "n" in the lower left corner of the smiley selector?".
- **Emote selector (lower left, screen UI):** A panel of emote icons grouped under Thought, Gesture, Rude and Playful. Below the Playful row, outside the icon grid, the plain word "beckon" sits at the bottom-left edge, partly cut off.

**What looks wrong against the request:** The word "beckon" at the bottom-left of the smiley selector is a loose text label, not an icon name under an icon. It appears to be a hover or focus label for the emote under the cursor, or a leftover tooltip, that was not cleared (guess; the request does not say what it should be).

**Also seen:** The chat log shows repeated "no room id" tracking messages, and the minimap labels overlap each other. The 3D room itself shows no obvious gaps or floating pieces.

**Likely pointed-at piece:** The Prancing Pony Inn, room 117079 (mume key 11103264). The request is about the emote UI, not the map, so this room is only the setting. Confidence is high that the question concerns the stray "beckon" label, but low on why it appears.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The emote picker shows a name only on hover, arrow keys or search.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1771.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 81492117f3b2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 81492117f3b2
- verdict: land
- check: emote_picker_smoke
- remaining: none
- source: storage/tmp/hardening/review-evening.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: emote_picker_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1771/a2b36fd61f1655ccb4e9eee1bd82a5de82989a74643912a2e8b6284e2020aef5-2026-12-31-117079-player.png
- <keep>/finds/after-pictures/MAPEDIT.1771/e314ea87825ffda17c15ea47cba3b50ecd79afa32b753c8fe376f6611ee551b0-2026-12-31-117079-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1771/84e3b3f279ede58dbbc60608b354cddc22628ebe3561bfb866b039a6b138058b-2026-12-31-picker-nothing-pointed-at.png
