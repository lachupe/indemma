---
id: "MAPEDIT.1851"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Weathertop reconstruction"
verification: {"visual": "Research suite and court match their descriptions with all mapped travel retained"}
topic_plan: "self"
fast_check: "place_by_hand drift and offline spec replay"
deep_check: "place_by_hand check and landing gate, whole rooms after package"
implementers: ["01a2ce69-2e48-7ee0-9cab-971303472c6a", "Weathertop reconstruction"]
stage: "in-progress"
branch: "mapedit/weathertop-1851"
worktree: "mume3d-weathertop-1851"
assignment: {"session": "01a2ce69-2e48-7ee0-9cab-971303472c6a", "name": "Weathertop reconstruction", "machine": "archalpha", "worktree": "mume3d-weathertop-1851", "branch": "mapedit/weathertop-1851", "started": "2026-12-31T23:51:25Z"}
---

# MAPEDIT.1851 — Weathertop — reconstruct the Necromancer’s works, Celepharn’s court and the star galleries

## Request

> Work on area layout, check for discrepancies, architecture.
> Implement required changes, start implementing the changes

Follow-up to the Necromancer and Dead Knight study, indemma-knowledge readings/necro-dk-2026-12-31 at 9c005ee. Compare its 93 rows with effective placement including hand decisions. Begin the build with connected architecture on both routes.

## Acceptance

- Give the research suite and royal hall coherent architectural treatment from their descriptions. Keep the centre heap, east encounter and the nine connected court positions distinct in one hall.
- Respect the existing tunnel and processional corrections, all doors and directed transitions, instance membership and surface portals. Check both ends of every affected way. No invented puzzle links.
- Check direction, room contact, clashes and unrelated geometry. Report outstanding reconstruction and visual checks separately.

## Validation

Capture rooms: 5132, 5133, 80001, 80003

Use place_by_hand drift, dry run and check, with offline spec replay and landing gate. Whole-room look after next scheduled bake at 5132, 5133, 80001 and 80003. No camera supplied.

## Edit and acceptance

The hand placement writer is tools/place_by_hand.py for the Weathertop rooms. Undo through the scoped branch diff. Found refresh belongs to the coordinator. Keep outside the active release.
