---
id: "FEAT.807"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1545"]
owner: "unassigned"
request_id: "5e0c216bfbdecf3c1d3cc09a666a0036"
requested_at: "2026-12-26T21:43:49Z"
verification: {"test": "smoke test"}
topic_plan: "self"
fast_check: "rented smoke tests"
deep_check: "review and landing gate"
implementers: ["64208652-83f0-4452-8229-dd427c229837", "Person menu: nod, follow, friend marks, Thurn", "people-menu"]
landed: "b300e671edfb 2026-12-27"
review: {"reviewer": "Opus subagent reviewer", "model": "opus", "day": "2026-12-27", "sha": "b664df9a71", "verdict": "land", "check": ["thing_card_smoke", "keeper_card_smoke"], "source": "independent review 2026-12-27 of b664df9a71, report returned to the building session", "topic": {}, "recorded_by": "64208652-83f0-4452-8229-dd427c229837", "landed": "b300e671edfb 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.807 — Add option to nod in the action menu on click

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
  "created_at": "2026-12-26T21:43:49Z",
  "description": "Add option to nod in the action menu on click",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 202070,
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
  "request_id": "5e0c216bfbdecf3c1d3cc09a666a0036",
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
    "received_at": "2026-12-26T21:43:56.465Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the Cosy Room (map id 123232, the current and viewed room) at height about 17 units, looking north (heading 0) and tilted down about 46 degrees. The player, Bimbarin, is not visible as a 3D figure. A figure labelled "Gandalf" stands in the foreground, south of the view.

**What is drawn:**
- **Ground:** grey-brown cobblestones cover the whole floor. The room description says "large pine planks", so the floor does not match the text.
- **North wall (far):** a timber-framed white wall with a dark wooden lintel. A central opening with a dark wood frame leads north into a further room or passage. Beyond it, a second roofed building with a dark tiled roof is visible.
- **West wall (left):** whitewashed, timber-framed, with two large windows and a mullioned window at the far end.
- **East wall (right):** grey stone or brick wall running along the right edge, with a low cap or ledge. The description says the glass window is in the eastern wall, but no east-wall window is clearly visible here.
- **Props:** a small lit lantern or light glow near the far north opening. No bed is clearly visible.
- **Figures:** Gandalf, standing near the bottom centre, with a yellow selection ring. A second figure with a teal ring stands mid-ground.
- **Labels/UI:** chat log at lower left; room text at top left; a minimap at top right showing Black Hill Village and Hunter's Cabin; a hotbar at bottom with Kill, Open, Close, Unlock and Lock; and a text box reading "Add option to nod in the action menu on click".

**What looks wrong against the request:** The request asks for a UI change (a nod option in the action menu), which is not about the map. Nothing in the 3D view shows a map defect that this request would fix. The only visible mismatch is the cobblestone floor versus the "pine planks" in the room text.

**Also seen:** the north opening's dark frame and the far building's roof look slightly out of scale with the walls. The request text is typed into the map-request box, not an action menu.

**Likely target:** No captured room or piece is clearly the subject. The request most likely refers to the client's action menu, not to Cosy Room (123232). Confidence: low.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The card and the right-click menu of a person or creature offer Nod; a press sends `nod <target word>` once, and is off where no sure target word exists or the client only observes.

## Validation

- tests/thing_card_smoke.gd: the card lists Nod and its press sends `nod gandalf`.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1545.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · b664df9a71 · Opus subagent reviewer

- reviewer: Opus subagent reviewer
- model: opus
- day: 2026-12-27
- sha: b664df9a71
- verdict: land
- check: thing_card_smoke, keeper_card_smoke
- source: independent review 2026-12-27 of b664df9a71, report returned to the building session
- recorded_by: 64208652-83f0-4452-8229-dd427c229837

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
