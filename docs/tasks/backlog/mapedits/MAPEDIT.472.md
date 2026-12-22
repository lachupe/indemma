---
id: "MAPEDIT.472"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "753c8cb67497381ce120655f9a97603e"
requested_at: "2026-11-07T17:11:23Z"
closed: "2026-11-20"
---

# MAPEDIT.472 — add an "instance entrance" here - for the western entrance into tharbard

## Request and captured context

```json
{
  "context": {
    "current_room": "11846",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11846"
  },
  "created_at": "2026-11-07T17:11:23Z",
  "description": "add an \"instance entrance\" here - for the western entrance into tharbard",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "753c8cb67497381ce120655f9a97603e",
  "rooms": [
    {
      "authored": {
        "centre": [
          249.0,
          -172.0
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
          249.0,
          -172.0,
          0.113891296088696
        ]
      },
      "key": "mume:1593807",
      "map_id": "11846",
      "mmapper_cell": [
        249,
        -172,
        0
      ],
      "name": "On a River Drawing Close to Tharbad"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c9dc3e975: space:tharbad has the hand way in "map:11846 west" (On a River Drawing Close to Tharbad 11846 to Outside the East Gate 11591); geo lists it in the space's hand_ways on main 594d0d6e0. No edit. Undo: drop that portal of tools/place_by_hand/tharbad.json. Visual acceptance: pending.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, 2026-11-15-2257.json):

> There is no entrance

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the city's way in west from On a River Drawing Close to Tharbad 11846 (to Outside the East Gate 11591) was a bare way of space:tharbad with nothing drawn; it now looks "model" with the gate icon, the city's water gate drawn at the way (tools/place_by_hand/tharbad.json, portal map:11846 west). Undo: drop "look" and "icon" of that portal and apply tharbad.json. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Nice! proportions are a bit off tho
