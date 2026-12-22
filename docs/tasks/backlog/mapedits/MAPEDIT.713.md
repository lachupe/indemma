---
id: "MAPEDIT.713"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b0941da770ab49b9e67f00b471cc3306"
requested_at: "2026-11-14T10:17:51Z"
closed: "2026-12-16"
---

# MAPEDIT.713 — no door to the north

## Request and captured context

```json
{
  "context": {
    "current_room": "3872",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3872"
  },
  "created_at": "2026-11-14T10:17:51Z",
  "description": "no door to the north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b0941da770ab49b9e67f00b471cc3306",
  "rooms": [
    {
      "authored": {
        "centre": [
          220,
          -12.25
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          220,
          -12,
          0
        ]
      },
      "key": "mume:16576292",
      "map_id": "3872",
      "mmapper_cell": [
        220,
        -13,
        0
      ],
      "name": "The Corridor"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T10:17:57.262Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code, not hand data. The door north of The Corridor 3872 (into the Scout Trainer's Room 3928) is flagged DOOR+HIDDEN in the map, and the room's words say "A door is in the northern wall", so it is in plain sight; but a hidden door is built only once Discovery has found it (MapPresentation.local_boundary: a hidden exit not found leaves no trace). The only way to say "seen" by hand is `side_kinds` with `gate` and `seen` true, and OverlaySchema accepts `gate` only on kind fence or hedge (a gate in a hedge or palisade), so a door in a stone wall cannot be stated. `door_looks` inlay/rockdoor would build it but draws a picture or rock face, wrong for an office corridor. Suggested fix: allow `seen` on a door of a built wall (a field such as `seen_doors` per side, or `seen` without `gate` on a stone side), read by MapPresentation.seen_gate()/local_boundary(); then one hand line on 3872 north. The same fix serves any hidden-flagged door the words name.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Decision 2026-12-11 (mapedit-decide-1211)

Closed without a question (2026-12-11): ADR 0297 (2026-12-09) already decides it. With Discovery off a door is drawn as it is, a secret one too; the concealment is Discovery's only (ADR 0327 for unfound secret ways down). The north door of 3872 shows by that rule.
