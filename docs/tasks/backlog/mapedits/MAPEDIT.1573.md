---
id: "MAPEDIT.1573"
kind: "mapedit"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d2f17a0810edbf225ef72c73690fc0c1"
requested_at: "2026-12-27T00:28:34Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "headless rule tests for the changed rule"
deep_check: "quick_gate landing on the tip; pictures of the room after the bake"
landed: "79b03fa24b36 2026-12-28"
implementers: ["Bugfixing", "Homestead map edits: Ingrove, log walls, floors", "Homestead mapedits", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "d0b81525-ae09-41a5-8f2f-9af3ea661568"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1573 — There are too few logs, can see through them from the outside

## Request and captured context

```json
{
  "context": {
    "current_room": "9548",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9548"
  },
  "created_at": "2026-12-27T00:28:34Z",
  "description": "There are too few logs, can see through them from the outside",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 237340,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 21.3,
      "looking_down_degrees": 1.1,
      "position": [
        7808,
        1.55,
        480
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "d2f17a0810edbf225ef72c73690fc0c1",
  "rooms": [
    {
      "authored": {
        "centre": [
          514,
          -65
        ],
        "frame": "space:homestead-road",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:homestead-road",
        "position": [
          514,
          -65,
          0
        ]
      },
      "key": "mume:4451917",
      "map_id": "9548",
      "mmapper_cell": [
        514,
        -65,
        0
      ],
      "name": "Inside the Settlement Walls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-27T00:28:40.659Z"
  }
}
```

## What the picture shows

**View:** The camera stands at eye level (height about 1.55) in the room "Inside the Settlement Walls" (map id 9548, the viewed and current room). It looks north-north-east (heading 21.3°, fov 72°) and tilts down about 1°.

**What is drawn:**
- **Ground:** grey cobblestone fills the foreground and right side. A grassy patch with yellow flowers sits centre-right, against a low grey stone edge.
- **Walls:** the large brush wall of stacked horizontal logs fills the upper half of the view, stretching left to right and receding toward a corner on the left. Its log ends are visibly spaced apart, with gaps of background between them, so the wall is thin and open. Blue sky shows above the roof at upper right.
- **Door/opening:** a dark wooden gate or door stands at left-centre, in a pale stone building with a small window. The exit list shows "west: door".
- **Props:** a wooden sign or board with red X marks stands at right-centre, against the wall. A second red-marked board appears at left-centre. A thatched roof rises above the logs at top-centre.
- **Labels:** the room name and description are drawn in the text panel, not on the 3D scene.

**What looks wrong against the request:** The request says there are too few logs and that one can see through the wall from outside. In the picture, the brush wall at centre-right has wide gaps between its logs, and sky and background show through them. The logs should be closer together or the gaps filled so the wall is solid. The wall in the room's north side (the wall the camera faces) is the likely target.

**Also seen:** The red-X marked boards look like placeholder or unfinished pieces. The overlay lists "Missing: Guardroom north", so part of the north side may be absent.

**Likely target:** Room 9548, "Inside the Settlement Walls", its north-facing brush wall segment. I am fairly confident (about 75%), since the gaps are clearly visible in this room's log wall.

_Read at intake on 2026-12-27 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Seen from outside at 9548, the settlement's log wall has no see-through gaps.
- The same wall rule holds for every wall built this way; doors and openings stay open.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1573.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Homestead work 2026-12-27

Cause: every log house drew logs thinner than its courses at the far (0.41 m) and middle (0.456 m) detail levels, courses 0.50 m apart and nothing behind them, so light showed through. Change (cd49b16c87): all three log parts and the course jitter in tools/house_lab fill the course at every level; assets/house_parts/vale_village/log-a, log-b, log-c regenerated. Affects every log house, not only Ingrove. Evidence: tests.test_log_houses.LogCourses failed before (0.5466 against 0.5516) and passes. Left: not seen in game; view from outside 9548.

## Independent review 2026-12-27 · 79b03fa24b · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: 79b03fa24b
- verdict: land
- check: test_log_houses.py
- remaining: View the wall from outside 9548 in game
- source: subagent review report, Homestead mapedits session 2026-12-27
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## Independent review 2026-12-27 · 34ae7a2051 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-sonnet-5-6
- day: 2026-12-27
- sha: 34ae7a2051
- verdict: land
- check: test_log_houses.py
- remaining: View the wall from outside 9548 in game after the bake
- source: subagent split review at 22877bd8df; 34ae7a2051 adds only the tool-written stand-in rows
- recorded_by: d0b81525-ae09-41a5-8f2f-9af3ea661568

## Hand-over 2026-12-27

claude/mapedit-homestead-logs-floors-1227 @ 34ae7a205118ec87f5c598cae18a35523a65f646 (split from the Ingrove work). Landing gate on the rented machine PASSED (3 of 3 Godot parts, 39 python modules); needs a bake.

## Verification 2026-12-28: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1573/9d6f1d4d6c340176e9d554197562394eb6142dc4e286cc4053cd22d617c86d08-2026-12-28-9548-player.png
- <keep>/finds/after-pictures/MAPEDIT.1573/5c5ddd5c9b7176a9caedbb46296578e76b2cd25d043cbf2d0c54c30d70f8b0b4-2026-12-28-9548-overview.png

## Verification 2026-12-28: failed

The landing a3dc2e22eecb names it in a `Fixes:` trailer, but its rooms (9548) printed the same before and after the package (tools/room_changes.py show MAPEDIT.1573): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

28 Dec, Bugfixing: the change IS in 0.5.1; the check that reopened this ticket does not see it (FIX.2214). Pictures of the release are ordered (probe/homestead-1228) and decide.

## Decisions and evidence

28 Dec, Bugfixing: release 0.5.1 looked at in own pictures (storage/topics/bugfixing-1224b/1572-1574-sheet.png, enlarged): log courses and gable at 9548 lie tight, nothing shows through. The 'unchanged' verdict is the check's fault (FIX.2214).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
