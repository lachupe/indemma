---
id: "MAPEDIT.163"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.163"
owner: "unassigned"
request_id: "ac0369b29a1f4143f092810e44a70d16"
requested_at: "2026-10-28T21:51:11Z"
closed: "2026-11-02"
---

# MAPEDIT.163 — i bet this is a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "97413",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97413"
  },
  "created_at": "2026-10-28T21:51:11Z",
  "description": "i bet this is a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ac0369b29a1f4143f092810e44a70d16",
  "rooms": [
    {
      "authored": {
        "centre": [
          29.0,
          -47.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          29.0,
          -47.0,
          6.81725549697876
        ]
      },
      "key": "fp:64c5fe548199",
      "map_id": "97413",
      "mmapper_cell": [
        29,
        -46,
        0
      ],
      "name": "Ippo's Barrack"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Triage (2026-10-28)

Rooms: Ippo's Barrack, map id 97413, key fp:64c5fe548199, cell (29,-46,0), area the Blue Mountains.
Legend home check: YES, already listed. It is in data/special_places.json legend_homes (id 97413) through the possessive-name rule in tools/special_places.py (POSSESSIVE, "Ippo's"); it is NOT in the hard-coded LEGEND_HOMES set. It has a layout_hand room entry (arrow census A037, shifted [0,-1,0]). So the user's guess is consistent with the census; the open work is the display: whether it is drawn as LayoutPlacement.LEGEND_HOME (hidden instance of its own, a door at its way in) or still a plain room. Check its current display and apply LEGEND_HOME as MAPEDIT.109 did if it is not. Entrance involved: FEAT.141. Group with MAPEDIT.160 and 161, and 164 (all at (23..29,-48..-44)).

Batch: MAPEDIT.160, 161, 163, 164 and 162 are one place (the Blue Mountains gate, cells x 23..32, y -48..-44), one worktree/spec if processed; MAPEDIT.159 is a look and goes with FEAT.144/145.

Outcome / batch / undo / visual acceptance: pending.

Outcome (2026-10-29): judged a legend home, the words support it (already in special_places legend_homes by its possessive name; a dead-end cave entrance behind a door at the pond, a keeper "ready to help you with your things", a private armoury rack, no shop flag). Now space:ippo-s-home (legend instance, one room, a door on the pond's north side, no cell); its arrow census A037 shift is gone. Undo: drop space:ippo-s-home from the spec and the layer (back to a plain room north of the pond; restore arrow:A037's two lines from git). Look at: the door at the pond. Batch: branch mapedit/batch-160-164 (one Blue Mountains batch, 2026-10-29, the user's choice "one batch, my read"; specs tools/place_by_hand/mapedit160_164_blue_mountains.json and mapedit161_halls_passage.json; land_hand.json LH.4). Visual acceptance: pending.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
