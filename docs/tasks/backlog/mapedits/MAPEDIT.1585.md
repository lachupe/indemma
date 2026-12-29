---
id: "MAPEDIT.1585"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e067617116d30cf683e9b06dd224ae4"
requested_at: "2026-12-28T17:06:47Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "the user's view, before and after, shows the acceptance"}
topic_plan: "self"
fast_check: "map-edit checks"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "db18f0915337 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "ce7601a6321a", "verdict": "land", "check": ["test_gate_of_its_wall.py"], "source": "storage/topics/bugfixing-1224b/review-independent-143.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "db18f0915337 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1585 — The archway is not dwarven and does not fit the doorway

## Request and captured context

```json
{
  "context": {
    "current_room": "69",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "69"
  },
  "created_at": "2026-12-28T17:06:47Z",
  "description": "The archway is not dwarven and does not fit the doorway",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 119562,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 264,
      "looking_down_degrees": -12,
      "position": [
        29,
        -8.06,
        24
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "9e067617116d30cf683e9b06dd224ae4",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -2
        ]
      },
      "key": "mume:5880434",
      "map_id": "69",
      "mmapper_cell": [
        25,
        -36,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:07:04.012Z"
  }
}
```

## What the picture shows

Kizdin Crafts (69). At the west doorway a plain round arch and projecting keystone leave black triangular corners under a rectangular lintel. Use the dwarven lining and fill both gaps. Check the opening from both sides.

_Read at intake on 2026-12-28 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The west doorway of 69 has an angular dwarven surround that fills the cut, without black corners, from 69 and from 68.
- Other dwarven doorways with the same round arch are counted; a fault of the rule is cured in the rule.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1585.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Blue Mountains assessment

The west opening joins 69 to 68. Fit the angular dwarven surround to the cut and close the corner gaps. Recheck from both sides after FIX.2197, the black geometry over the adjoining halls.

## Decisions and evidence

28 Dec, agreed with the Blue Mountains session (board e03fa375419b): gate-wide on the fitted dwarven side, 69 west included; the clear opening is kept; natural/natural and look-only faces keep the rock arch; Moria is excluded (by their message, on the user's word).

## Independent review 2026-12-29 · 38e6029b305b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 38e6029b305b
- verdict: hold
- check: test_gate_of_its_wall.py
- source: storage/topics/bugfixing-1224b/review-independent-141.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Moria: 31 ways open for the Moria design (2026-12-29)

The new rule (a kit's own gate frames a way where a kit wall lines the far room) keeps an exception for Moria: agreed with the Blue Mountains session on 28 Dec (board message e03fa375419b), Moria's ways are decided with the Moria design. The rule holds for every other people's wall. These 31 ways keep the rock arch and are OPEN for the Moria design track (way, rooms): - 34288:west / 37202:east (Granite Hallway / Guard Chamber) - 34288:south / 34289:north (Granite Hallway / Chamber of Meditation) - 34307:west / 34462:east (An Ebony Hallway / Guard Chamber) - 34308:west / 37617:east (An Ebony Hallway / Throneroom) - 34309:west / 34459:east (An Ebony Hallway / A Guard Room) - 34362:east / 34363:west (Bend in the Dark Road / Edge of an Underground Lake) - 34374:south / 38534:north (The Mines of Khulakal / Well-trodden Passageway) - 37072:north / 37073:south (Small Avenue / Abandoned Quarters) - 37096:west / 37097:east (Prison Cave / Prison Cell) - 37096:north / 37099:south (Prison Cave / The Treasury) - 37096:east / 37098:west (Prison Cave / Prison Cell) - 37205:south / 37349:north (Cavern of Silence / Dark Tunnel) - 37321:east / 37361:west (Guard Cave / The Secret Treasure Hoard) - 37332:south / 37333:north (Damp Passage / Damp Winding Stair) - 37351:south / 38204:north (Very Large Cave / An Ossuary) - 37356:west / 37360:east (Temple of the Dark Lord / Slave Pit) - 37391:south / 37392:north (Dark Sloping Tunnel / Dark Sloping Tunnel) - 37419:west / 37420:east (The Mines of Khulakal / A Small Chamber) - 37470:east / 37475:west (Odious Chamber / Narrow Access) - 37828:west / 37829:east (Abandoned Passage / Avenue) - 37836:south / 104899:north (Underground Corridor / Collapsed Junction) - 37905:north / 37906:south (Stairway / Exhausted Mines) - 37913:west / 37914:east (Exhausted Mines / Sloping Passage) - 37926:south / 37927:north (A Damp Side Passage / A Damp Side Passage) - 38034:west / 38035:east (A Dark Passage / A Dark Passage) - 38055:north / 38120:south (A Dark Sloping Road / A Steep Rampway) - 38070:south / 38071:north (Miners' Barracks / A Tunnel through Walls) - 38090:north / 38091:south (End of the Hidden Tunnel / Hidden Tunnel) - 38202:west / 38203:east (The King's Cave / The King's Private Hoard) - 95028:south / 95029:north (Dark Road / Underground Stream) - 95854:west / 95855:east (Passage along a Fault / Exposed Vein)

## Independent review 2026-12-29 · edf4b0008ada · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: edf4b0008ada
- verdict: land
- check: test_gate_of_its_wall.py
- source: storage/topics/bugfixing-1224b/review-independent-142.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · ce7601a6321a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: ce7601a6321a
- verdict: land
- check: test_gate_of_its_wall.py
- source: storage/topics/bugfixing-1224b/review-independent-143.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
