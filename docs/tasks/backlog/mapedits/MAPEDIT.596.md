---
id: "MAPEDIT.596"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "303b081324cef74f84cce6c866ef4aa8"
requested_at: "2026-11-12T22:44:15Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:58:46Z"}
---

# MAPEDIT.596 — here the description literally states, to the east there is dense thicket of stems and thorns, which

## Request and captured context

```json
{
  "context": {
    "current_room": "120846",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120846"
  },
  "created_at": "2026-11-12T22:44:15Z",
  "description": "here the description literally states, to the east there is dense thicket of stems and thorns, which makes travel impossible",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "303b081324cef74f84cce6c866ef4aa8",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.0,
          -111.0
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
          210.0,
          -111.0,
          2.65200400352478
        ]
      },
      "key": "mume:11292957",
      "map_id": "120846",
      "mmapper_cell": [
        210,
        -111,
        0
      ],
      "name": "Walls of Stone and Thorns Surrounding a Thistle Patch"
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

## Triage 2026-11-14 (arch worker, intake of 11 desktop requests)

Group A, the blocker/hills class around 1204xx-1208xx (MAPEDIT.589-598): a closed side drawn as a walkable slope or rock where the
words name a cliff, thorns, thistles, a ditch or an old wall, and rooms drawn as hills that only lie along hills. These are the
samples of RC1, the blocker/hills redo (FEAT.226 round 7, branch feat/226-hills-r7 c3d54388b, coded, NOT baked or landed;
plan storage-notes/blockers/blocker-looks-plan-2026-11-12.md). Owner: that track, not a mapedit batch. Do not hand-fix these rooms;
verify each one against its words after feat/226-hills-r7 lands, and only what it leaves wrong becomes a hand fix.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

One part belongs to FIX.375; see its note of 2026-12-21.
