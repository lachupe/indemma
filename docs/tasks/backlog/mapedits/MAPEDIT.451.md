---
id: "MAPEDIT.451"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a982c39643599e82dd05697d880ed333"
requested_at: "2026-11-01T11:47:31Z"
closed: "2026-11-20"
---

# MAPEDIT.451 — this room should be higher

## Request and captured context

```json
{
  "context": {
    "current_room": "16435",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16435"
  },
  "created_at": "2026-11-01T11:47:31Z",
  "description": "this room should be higher",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a982c39643599e82dd05697d880ed333",
  "rooms": [
    {
      "authored": {
        "centre": [
          388.0,
          -155.0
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
          388.0,
          -155.0,
          15.7880430221558
        ]
      },
      "key": "mume:1412441",
      "map_id": "16435",
      "mmapper_cell": [
        388,
        -155,
        0
      ],
      "name": "On the Slopes of a Rising Ridge"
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

Reopened 2026-11-07 (main coordinator): HS.451 (16435 at least 2 over 16434) was held back from the landing as the likely cause of HS.56 coming up short (97472 over 16350: 7.74, wants 7.80). It goes to batch E4 (Redhorn): find a height for 16435 that keeps HS.56, checked with the heights-only probe.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): HS.451 (16435 at least 2 over Rocky Turf 16434) is put back in data/overlays/heights_hand.json together with HS.660 (16435 at least 15 over the Threshold of Moria 16350; the shipped 72.50 stood 10.6 over, about 76.9 asked) and HS.661 (97472 at least 8.4 over 16350, a 0.6 margin over HS.56's 7.8, which 97472 missed by 0.06 after HS.451 alone). NOT checked by a probe: there is none, the coordinator decided package 4's bake is the probe, so these three are to be checked in the integrator's bake (read HS.56, HS.451, HS.660, HS.661 in step 10's verify); if it misses one, the integrator drops it and reopens the ticket. Undo: drop the three statements and bake again. Visual acceptance: pending.

Reopened 2026-11-08 (map-edit coordinator, from the main coordinator's pkg12 release verify): HS.451, HS.660 and HS.661 were held back (branch mapedit/pkg-1108-1-held, b2015d0d8). The verify measured HS.56 97472 over 16350 at 7.74 (wants 7.80), HS.660 16435 over 16350 at 10.99 (wants 17.00), and HS.661 missed too. The height solve does not lift 16435 far enough above the Threshold, and the meadow 97472 stays short of HS.56 even with HS.451 dropped. A later batch must find why the solve gives these up (the soft order fact hand:redhorn-16292-16435 in data/world/terrain_facts_hand.json; neighbours pinning 16435) before writing new statements. The landing package's bake is the only check.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): as MAPEDIT.325: HS.689 states 16435 at 79 (`at`, after the solve), so it no longer depends on HS.451/HS.660 or the soft order fact the solve gave up; HS.451/660/661 stay out. Undo: drop HS.689 and bake again. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> could be a bit lower now. there is a similar ticket, they might be combined
