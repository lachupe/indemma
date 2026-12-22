---
id: "MAPEDIT.691"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "912b57adcb686afa7164caf0a20eb227"
requested_at: "2026-11-13T21:28:28Z"
closed: "2026-12-12"
---

# MAPEDIT.691 — the tower to the north is better then that. It should have a few storeys, should be visible that its

## Request and captured context

```json
{
  "context": {
    "current_room": "5284",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5284"
  },
  "created_at": "2026-11-13T21:28:28Z",
  "description": "the tower to the north is better then that. It should have a few storeys, should be visible that its ruined, but has storeys",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "912b57adcb686afa7164caf0a20eb227",
  "rooms": [
    {
      "authored": {
        "centre": [
          289.0,
          -77.0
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
          289.0,
          -77.0,
          2.17476224899292
        ]
      },
      "key": "mume:3893664",
      "map_id": "5284",
      "mmapper_cell": [
        289,
        -77,
        0
      ],
      "name": "Ruined Overlook"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Open: the tower north of the overlook (space:inside-a-ruined-tower, 7 storeys, rule tower, Dunedain, ruined by its reading) already has the data a ruined tower with storeys needs; what is missing is the look: the row `building:numenorean-tower-ruined-shell` (storeys open, breach in the wall) is briefed, not made. Nothing to add by hand. Visual acceptance: pending.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Done on main: since 5e6b701fe (2026-11-19, after this request) a Dunedain ruined tower's front is the model `mapedit_models_numenorean_tower_ruined_shell` (bake/building_fronts.py TOWER_PICKS, the row building:numenorean-tower-ruined-shell, modelled and installed 2026-11-15: storeys open, a breach in the wall). The tower north of the overlook is space:inside-a-ruined-tower (7 rooms, house_model, culture dunedain, state ruined, front 5284 north). Staged shots: look at the tower north of Ruined Overlook 5284.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done on main, evidence in the record (worker 2026-12-01)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.
