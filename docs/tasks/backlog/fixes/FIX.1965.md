---
id: "FIX.1965"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1549"]
owner: "unassigned"
request_id: "4e967e90ba40c29cd2c39f017d401842"
requested_at: "2026-12-26T21:49:36Z"
verification: {"scenario": "The reported north door is drawn right in the room"}
topic_plan: "self"
fast_check: "rented smoke"
deep_check: "quick_gate --landing"
implementers: ["740882d6-588e-4702-9566-9050322204ac", "Doors: sticking out, flicker, no highlight", "doors session"]
landed: "320992284236 2026-12-27"
landed_work: "5359d801aba3"
review: {"reviewer": "indemma-reviewer subagent", "model": "claude-opus-5-6", "day": "2026-12-27", "sha": "5359d801aba3", "verdict": "land", "check": ["door_both_sides_smoke"], "remaining": "Picture check of the north door at 123242; the rented run of door_both_sides_smoke at this SHA was not finished when judged (reviewed by reading and by a count over the baked edges)", "source": "reviewer subagent's hand-back message to the coordinator, FIX.1965 re-review at 5359d801ab", "topic": {}, "recorded_by": "740882d6-588e-4702-9566-9050322204ac", "landed": "320992284236 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1965 — the door north is no highlighted

## Request and captured context

```json
{
  "context": {
    "current_room": "123242",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123242"
  },
  "created_at": "2026-12-26T21:49:36Z",
  "description": "the door north is no highlighted",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 151830,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1312.13,
        21.39,
        257.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "4e967e90ba40c29cd2c39f017d401842",
  "rooms": [
    {
      "authored": {
        "centre": [
          108,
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
          108,
          -50,
          0
        ]
      },
      "key": "mume:10112450",
      "map_id": "123242",
      "mmapper_cell": [
        108,
        -50,
        0
      ],
      "name": "Goat Paddock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:49:43.399Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks straight north (heading 0) and tilts about 46° downward from a high position, giving a wide overhead view over the ground. The viewed and current room is Goat Paddock (map id 123242). The player, Bimbarin, stands near the bottom centre of the picture, with Gandalf labelled just north-east of him.

**2. What is drawn:**
- **Ground:** Mostly pale green grass with patches of brown mud and a worn dirt track running north from the lower middle toward the top centre.
- **North of the player:** The dirt track and open grass. A dark grey boulder and reddish-brown rocks sit mid-field, slightly north-east. No door or gate marker is clearly visible on this side.
- **East and south-east:** Large grey and white boulders, with a dark rock pile. A "Slithering snake" label sits to the right of the player.
- **West:** Large pale boulders along the left edge, forming a hill ridge.
- **Other:** A large dark-green tree in the upper right. A cyan ring is drawn under the player. The HUD shows "Door: s · door" at bottom right and the exit strip reads "N (door)" and "E [door]".
- **Height:** Terrain is flat, with boulders as the only vertical features. No walls, fence or paddock enclosure is clearly visible in the frame.

**3. What looks wrong against the request:**
- The request says the north door is not highlighted. In the picture, no highlight marks a north door. The room text lists "N (door)", so the north door exists in the data but is not drawn as highlighted in the 3D view.
- The HUD target marker shows "Door: s · door", so the highlight appears to go to the south door instead of the north one. This is a guess from the small label.
- Also seen: the paddock's high sapling walls described in the room text are not visible in the picture. The area looks like open hills, which may mean the walls are missing or hidden.

**4. Likely pieces:** The Goat Paddock room, id 123242, most likely, with the north-door highlight as the faulty piece. Confidence is moderate, because the highlight appears in the HUD label and the north exit is listed in the text but the screenshot does not show a clear north door.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- At Goat Paddock (map id 123242) the north door is shown as a door as the east one is.
- A rule test guards the rule.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1549.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 5359d801aba3 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 5359d801aba3
- verdict: land
- check: door_both_sides_smoke
- remaining: Picture check of the north door at 123242; the rented run of door_both_sides_smoke at this SHA was not finished when judged (reviewed by reading and by a count over the baked edges)
- source: reviewer subagent's hand-back message to the coordinator, FIX.1965 re-review at 5359d801ab
- recorded_by: 740882d6-588e-4702-9566-9050322204ac

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
