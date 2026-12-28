---
id: "FIX.1970"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1546"]
owner: "unassigned"
request_id: "0d67e0497d4679fb14a22531d0eac1e8"
requested_at: "2026-12-26T21:45:17Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
implementers: ["log lines side session"]
landed: "fd3ba842f62c 2026-12-27"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "opus", "day": "2026-12-27", "sha": "6acf2a7343", "verdict": "land", "check": ["quiet_looks_smoke", "log_settings_smoke"], "source": "reviewer's report to the builder session, 2026-12-27: verdicts carry over to this change once config_include_smoke passes, which the landing gate at 6acf2a7343 shows", "topic": {}, "recorded_by": "143f6183-800b-4681-aee6-b333f9882fff", "landed": "fd3ba842f62c 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1970 — this messages about auto examines, equipmentauto etc are not needed in this window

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
  "created_at": "2026-12-26T21:45:17Z",
  "description": "this messages about auto examines, equipmentauto etc are not needed in this window",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 167256,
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
  "request_id": "0d67e0497d4679fb14a22531d0eac1e8",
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
    "received_at": "2026-12-26T21:45:23.861Z"
  }
}
```

## What the picture shows

**View:** The camera sits at about (1232, 17, 224) with heading 0 (north), tilted about 46° down, FOV 40. It looks at the Cosy Room (map id 123232), where the player Bimadur stands. The room is the viewed and current room.

**What is drawn:**
- **Background 3D view:** warm tan cobblestone or brick ground in the lower centre. A dark timber-framed wall with a diamond-paned window runs up the left side. A pale plaster wall with dark beams is at the far right edge.
- **Selection ring:** a yellow ring glows at the bottom centre, around the player's feet.
- **Overlay (right-centre):** an "Equipment & inventory" panel with a paper-doll figure (battle axe in the right hand, vest and trousers worn), an inventory list (a well-thumbed book, a lantern, a leather backpack), and a Ground tab.
- **Message log (bottom-left):** chat and system lines, including Gandalf's dialogue and lines tagged "(auto: inventory window)" and "(auto: collector)".
- **Room panel (top-left):** the Cosy Room description, Gandalf standing here, and an "N (door)" exit label.
- **Request box (bottom-centre):** "map request (what is wrong here?)" with the typed text.

**What looks wrong against the request:** The request says the auto-examine, equipment-auto and inventory-auto messages are not needed in this window. The offending items are the log lines in the bottom-left text panel, around y 898–1100: "equipment (auto: inventory window)", "inventory (auto: inventory window)", "examining a well-thumbed book (auto: collector)", "examine (auto: inventory window)". They should be removed from this window's output. The mapedit and picture lines ("sent to the Indemma project") are also visible in the log, but the request does not mention them.

**Also seen:** Nothing in the 3D room appears broken. No gaps, floating pieces, or grey slabs are visible. The paper-doll slots are dim but not wrong.

**Likely target:** The log lines tagged "(auto: inventory window)" and "(auto: collector)" in the bottom-left panel. I am fairly confident (about 80%) about this, since the request is about text, not the map. The map itself is probably not the subject. The Cosy Room (123232) is the only room captured, so any map change would be to it, but I see no sign the request needs one.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The Log shows no "(auto: ...)" line unless the player switches them on (Log menu, View, Settings).
- Each such line is in the Transcript, so the player can still see that the command ran (the user, 2026-10-15).
- The lines are kept: switching them on brings back those already written.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1546.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 45bb257d6a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: opus
- day: 2026-12-27
- sha: 45bb257d6a
- verdict: land
- check: quiet_looks_smoke, log_settings_smoke
- source: reviewer's report to the builder session, 2026-12-27, after 45bb257d6a
- recorded_by: 143f6183-800b-4681-aee6-b333f9882fff

## Independent review 2026-12-27 · 6acf2a7343 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: opus
- day: 2026-12-27
- sha: 6acf2a7343
- verdict: land
- check: quiet_looks_smoke, log_settings_smoke
- source: reviewer's report to the builder session, 2026-12-27: verdicts carry over to this change once config_include_smoke passes, which the landing gate at 6acf2a7343 shows
- recorded_by: 143f6183-800b-4681-aee6-b333f9882fff

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
