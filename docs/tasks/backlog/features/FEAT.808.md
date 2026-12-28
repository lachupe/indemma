---
id: "FEAT.808"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1547"]
owner: "unassigned"
request_id: "3b93d2a3442318418942532e61eaa83a"
requested_at: "2026-12-26T21:46:39Z"
verification: {"test": "smoke test"}
topic_plan: "self"
fast_check: "rented smoke tests"
deep_check: "review and landing gate"
implementers: ["64208652-83f0-4452-8229-dd427c229837", "Person menu: nod, follow, friend marks, Thurn", "people-menu"]
landed: "b300e671edfb 2026-12-27"
review: {"reviewer": "Opus subagent reviewer", "model": "opus", "day": "2026-12-27", "sha": "b664df9a71", "verdict": "land", "check": ["smart_panel_smoke", "follow_protect_smoke", "thing_card_smoke"], "source": "independent review 2026-12-27 of b664df9a71, report returned to the building session", "topic": {}, "recorded_by": "64208652-83f0-4452-8229-dd427c229837", "landed": "b300e671edfb 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.808 — add quick actions on becons to follow, add action in menu to follow

## Request and captured context

```json
{
  "context": {
    "current_room": "123232",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123232"
  },
  "created_at": "2026-12-26T21:46:39Z",
  "description": "add quick actions on becons to follow, add action in menu to follow",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 214102,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1232,
        17.05,
        223.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3b93d2a3442318418942532e61eaa83a",
  "rooms": [
    {
      "authored": {
        "centre": [
          103,
          -49
        ],
        "frame": "space:cosy-inn",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          103,
          -48,
          0
        ]
      },
      "key": "mume:4831075",
      "map_id": "123232",
      "mmapper_cell": [
        103,
        -49,
        0
      ],
      "name": "Cosy Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:46:45.929Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0) from high above the room, tilted about 46° down, with a 40° field of view. It is centred on Cosy Room (map id 123232), which is both the current and the viewed room.

**What is drawn:**
- **Floor:** pale grey-brown cobblestones or flagstones.
- **Walls:** whitewashed plaster with dark timber framing. The left and right walls are tall, with large multi-pane windows set in the framing. A small leaded window sits on the left wall, near the middle distance.
- **North (far):** a dark wooden door in the middle of the far wall, the N exit labelled "N (door)" in the description. Beyond it, a cobbled area and more stone walls.
- **South (near):** open toward the viewer, with the bottom edge of the room cut off by the screen.
- **East/west:** outside the walls on the right, grass and a low stone wall. The right-hand wall shows stone and brick.
- **Figures:** Gandalf stands near the bottom centre with a gold ring under him and a name label above. A second figure with a cyan ring stands mid-room, probably the player, Bimbarin (a guess).
- **Labels/UI:** the 3D view has no beacon drawn. The bottom action bar has Kill, Open, Close, Unlock and Lock buttons, and a "Tgt: Gandalf" box with "Door: n · door" at lower right.

**What looks wrong against the request:**
- The request asks for quick actions on beacons. No beacon appears in the 3D view, and no beacon-related button shows on the action bar.
- The request asks for a follow action in the menu. The bottom action bar has no follow button, and the picture shows no follow entry.

**Also seen:**
- The stone wall at the right edge meets the grass without a visible corner, and the top of the view shows a cobbled area with no clear wall edge.

**Likely target:** Cosy Room, map id 123232. I am fairly confident (about 80%), since it is the only captured room and the viewed one. The target is probably the action-bar or menu code rather than any room geometry, but I cannot confirm that from the picture.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The card and the right-click menu of a creature offer Follow (Stop following for the one followed); not for the player's own followers or mount, nor one fighting the player.
- When someone beckons the player (MMapper.Room.Social beckon at you) and they are in the room, the strip under the minimap offers 'Follow <name>'; a press sends `follow <target word>` once; the offer goes once the player follows them.

## Validation

- tests/follow_protect_smoke.gd (a creature is offered `follow orc`, the player's own follower is not) and tests/smart_panel_smoke.gd the_beckon() (a beckon offers Follow large; a press sends `follow gandalf`).

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1547.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · b664df9a71 · Opus subagent reviewer

- reviewer: Opus subagent reviewer
- model: opus
- day: 2026-12-27
- sha: b664df9a71
- verdict: land
- check: smart_panel_smoke, follow_protect_smoke, thing_card_smoke
- source: independent review 2026-12-27 of b664df9a71, report returned to the building session
- recorded_by: 64208652-83f0-4452-8229-dd427c229837

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
