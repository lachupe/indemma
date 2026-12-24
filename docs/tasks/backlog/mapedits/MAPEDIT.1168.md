---
id: "MAPEDIT.1168"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "879878b0dd139307f79a8d40b8f7d935"
requested_at: "2026-11-25T22:07:57Z"
landed: "83f9b6ab6dbc 2026-12-19"
visual_proof: {"landed": "83f9b6ab6dbc 2026-12-19", "scope": "2068ae3500156022c5d77bd9bca89aac1928e8aadb861a83df86e64d424a73b6", "cameras": [], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the bridge of room 21229 is now a modelled fallen oak trunk spanning the river from the north bank to the south bank. It has bark, moss, broken branch stubs and a splintered crown end (21229-close, 21229-play-north, 21229-play-south), which is the room's own words 'A Fallen Tree Bridges the River', in place of the old built log deck"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session during the rounds; applied to the later round's passes under the same instruction", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1168 — this bridge needs a better model

## Request and captured context

```json
{
  "context": {
    "current_room": "21229",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21229"
  },
  "created_at": "2026-11-25T22:07:57Z",
  "description": "this bridge needs a better model",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "879878b0dd139307f79a8d40b8f7d935",
  "rooms": [
    {
      "authored": {
        "centre": [
          385,
          -197
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          385,
          -197,
          4.27308702468872
        ]
      },
      "key": "mume:283324",
      "map_id": "21229",
      "mmapper_cell": [
        385,
        -197,
        0
      ],
      "name": "A Fallen Tree Bridges the River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:08:02.831Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): not a layout change: the fallen-oak bridge 21229 is drawn by the bridge rule (src/runtime/bodies/object_bridges.gd, words pick planks, stone, rope or lashed logs). Installed, unplaced models that could be its look: lcplants_fallen_trunk_b (a 9 m fallen trunk with its root plate) and icons_hollow_oak_trunk_fallen_span (36 m, MAPEDIT.842's); taking one as a bridge's model is the place-assets track (a model bridge as data/props/bridges.json `model`, as the Last Bridge has). Left open for that track.

## Model plan (2026-12-11)

- Thing: `lcplants_fallen_trunk_b (pack lcplants-1116); alternative icons_hollow_oak_trunk_fallen_span`
- Classification: READY
- Place: map room 21229 A Fallen Tree Bridges the River (Fangorn), the River Limlight
- Culture: neutral (an old Fangorn oak)
- Tone: ancient, rotten, mossy, wet
- Existing models checked: installed pieces lcplants_fallen_trunk_b (a 9 m fallen trunk with its root plate) and icons_hollow_oak_trunk_fallen_span (36 m, MAPEDIT.842, too long for one cell); building:hollow-oak-trunk-fallen-span is installed
- Verdict: FIT: no new model. Place the existing trunk as the bridge model through data/props/bridges.json `model` (the way the Last Bridge has one); never rescale it; the span is the place-assets track.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Verification hand-off 2026-12-21

Verification captures run as one detached job on the laptop (tools/job.sh verify-682-laptop3: verify_tickets.py capture --local, 61 views, one Godot run). The pictures land in the laptop's storage/ticket-shots/2026-12-21-*/. Next: verify_tickets.py judge on that folder, then apply. The model-generator session is archived; any verifier takes it.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1168/2026-12-24-21229-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session during the rounds; applied to the later round's passes under the same instruction. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
