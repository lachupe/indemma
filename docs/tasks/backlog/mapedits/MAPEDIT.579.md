---
id: "MAPEDIT.579"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b3c468d1a88c518ba26d55b4f932b846"
requested_at: "2026-11-13T16:19:07Z"
closed: "2026-12-16"
---

# MAPEDIT.579 — it seems this room is just below the bridge to the east. And the bridge to the east must be way high

## Request and captured context

```json
{
  "context": {
    "current_room": "13671",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13671"
  },
  "created_at": "2026-11-13T16:19:07Z",
  "description": "it seems this room is just below the bridge to the east. And the bridge to the east must be way higher then it is right now. SO the room may be moved east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b3c468d1a88c518ba26d55b4f932b846",
  "rooms": [
    {
      "authored": {
        "centre": [
          327.0,
          -193.0
        ],
        "frame": "space:beneath-the-mountain-pass",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          325.0,
          -193.0,
          3.37469553947449
        ]
      },
      "key": "mume:3231470",
      "map_id": "13671",
      "mmapper_cell": [
        327,
        -193,
        0
      ],
      "name": "Beneath the Mountain Pass"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome 2026-11-13 (batch 1113)

Skipped 2026-11-13 (batch 1113, no edit made).

## Open questions

- Raising the bridge: Mountain Bridge 13669 has no entry in heights.json rooms (the bridge deck's floor comes from the span code between 13668 and 13670, not from a room floor), so a height statement on it would be held. Which of these does the user want: (a) a hand `at` floor for 13669 in units (needs a number: the bridge is "more than one hundred feet long", over a gorge; today's floor is unknown to me, 13668 is 17.03 and 13670 about the same), (b) a bridge span reading with a rise (readings.json `add` of a span), or (c) wait for the bridge-end work (tests/test_bridge_end_doors.py landed on main today)?
- "the room may be moved east": Beneath the Mountain Pass 13671 is a miniature (space:beneath-the-mountain-pass) in the east side of Rough Hills 13532's cell by the user's own hand (2026-10-07: "should be moved to the west, into the 13532, as a miniature cave room"). Moving it east under the bridge cell (326,-193) reverses that; the user's new words say "may". Needs a decision before an edit: keep the miniature in 13532's cell and raise the bridge, or put 13671 under 13669 (a room of the world one storey under the bridge, with 13532's east way a jump)?

## Request again 2026-11-17

The user's mrequest 51665af4d7b0ffd6b9d9e5f8c1e60064 (2026-11-17T22:05Z, Beneath the Mountain Pass 13671), filed here as a follow-up:

> this room shall be below the bridge quite below

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/mapedit_1119_mountain_pass.json: Beneath the Mountain Pass 13671 in the world in Mountain Bridge 13669's cell, the bridge standing `over` it (as the crevice's rope bridge 104816), so the room lies under the deck, east of Rough Hills 13532; the hand miniature in 13532's cell (2026-10-07) rejected. Left 2026-11-19: needs code: "the bridge much higher": the bridge deck's height comes from the span between 13668 and 13670, not a room floor, so no height statement reaches it (FEAT.18, room heights from the text: "some thirty feet above the ground"). Undo: drop the spec's two lines and apply again. Visual acceptance: pending.

Reverted 2026-11-19 (package m1119m, its release bake's side-piece verify): the spec's move stopped the bake. With 13671 in the bridge's cell
at about the bridge's floor (14.8 under a deck at 16.9, two units, not "thirty feet"), Rough Hills 13532's east way into it is a cave-kit
wall with a doorway, and the whole wall stands in Mountain Bridge 13669's clear box on the ground (T9's deck and approach, measured on the
ground with no regard to the deck's height), so the kit laid no wall at all: T8 "enclosure does not run 3 units" on 13532:east|13671:west
(twice), and 13671's north and south sides left walkable with no exit (the bridge's ways). Both halves need code before this can go in:
(1) the bridge's deck much higher (its floor comes from the span 13668-13670, no statement reaches it: see above), and (2) a bridge's
clear box that leaves out what stands wholly under a high deck (a room `over`-ed by a bridge keeps its own walls). The spec
(tools/place_by_hand/mapedit_1119_mountain_pass.json) and its three layout_hand lines are taken out; the miniature in 13532's cell
(2026-10-07) stands again. Back to fixing.

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: folded into MAPEDIT.1423, the one bridge ticket (with a review of all bridge models).
