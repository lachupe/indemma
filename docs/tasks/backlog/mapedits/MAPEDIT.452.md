---
id: "MAPEDIT.452"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "220be6f667035bdf23cb7e466a209afd"
requested_at: "2026-11-01T11:55:28Z"
landed: "9785608c9fbf 2026-12-10"
asked_user: "2026-12-16 9785608c9fbf e7792728eac17493 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.452 — east is still looking absolutelly impossible to traverse and yet there is an exit in both directions

## Request and captured context

```json
{
  "context": {
    "current_room": "16290",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16290"
  },
  "created_at": "2026-11-01T11:55:28Z",
  "description": "east is still looking absolutelly impossible to traverse and yet there is an exit in both directions.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "220be6f667035bdf23cb7e466a209afd",
  "rooms": [
    {
      "authored": {
        "centre": [
          390.0,
          -153.0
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
          390.0,
          -153.0,
          14.6739130020142
        ]
      },
      "key": "mume:715490",
      "map_id": "16290",
      "mmapper_cell": [
        390,
        -153,
        0
      ],
      "name": "A Rocky Path"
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

Triage 2026-11-14 (arch): not a hand fix, and no open ticket covers it. On main A Rocky Path 16290 (floor 68.9) stands 4.4 over the lake (16466, 64.5), both sides drawn as slopes (FIX.294's rule, landed 2026-10-25, before this request: the user still sees it impassable); 16291 south of it is 1.25 over the lake. No height statement can cap a road room under the water (statements only raise), so a lower or gentler shore is code: a follow-up of FIX.294 (the walked shore ramp). A look on the next release first; captures were blocked by FIX.514 today.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o452): the east exit to the lake is a shore height question (FIX.294 follow-up), not a wall. Not in this branch. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Fixed 2026-12-10

fix/hunt-1210 (landed in pkg17b, 763dcacc8d): a way between water and land is an open way, not a barred ford (bake/edges/kinds.py way_kind_of), so no stone or reed course is laid across a river crossing (sides cause C).
