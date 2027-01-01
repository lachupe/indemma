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
review: {"reviewer": "Deep layout independent review", "model": "Codex", "day": "2027-01-01", "sha": "b9e01569f80a", "verdict": "land", "check": ["hand_edits_hold_smoke"], "remaining": "Whole-room look at 5132, 5133, 80001 and 80003 after the next scheduled package", "source": "storage/readings/necro-dk/deep-review.md and pre-review.md", "topic": {}, "recorded_by": "01a2ce69-2e48-7ee0-9cab-971303472c6a"}
implementers: ["01a2ce69-2e48-7ee0-9cab-971303472c6a", "Weathertop Deep 1851", "Weathertop reconstruction"]
stage: "handed-over"
branch: "mapedit/weathertop-deep-1851@e4efd1c5e9b18450044ad78efd15fd531c73ce70"
worktree: "mume3d-weathertop-deep-1851"
stage_note: "26 rooms. Live probe against 7905a77fa8 changes only 15 rectangles of 30057 rooms, all 213 directions meet including both stair faces, 0 drift. Whole-room sample 20 changes of 5072, all in scope. Prior Deep discrepancies resolved. 103 focused tests, parity and gate (4 smokes and 30 Python modules) passed. Technical art addendum indemma-knowledge readings/necro-dk-1231 1b1d2ea6. Next scheduled package needs found refresh and whole-room views 5132, 5133, 80001, 80003."
assignment: {"session": "01a2ce69-2e48-7ee0-9cab-971303472c6a", "name": "Weathertop reconstruction", "machine": "archalpha", "worktree": "mume3d-weathertop-deep-1851", "branch": "mapedit/weathertop-deep-1851@e4efd1c5e9b18450044ad78efd15fd531c73ce70", "started": "2027-01-01T04:24:10Z"}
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

## Architecture and placement check

Branch mapedit/weathertop-1851 @ 299140772d, 23 rooms. Authoritative frame from the release store already includes the long tunnel and processional corrections and finished research walls. Preserve them. Move Athoin north one cell because its former footprint intersected 79976 and 79977 at a high crown. The two-room shell sample now peaks at 36 m over a 32 m span. Join the service bypass around the cache, size both study rooms at 12 m while retaining 10 m of contact at both doors, and keep the laboratory over the chute. Use one ceiling group on the existing 48 m court. All 203 internal directions and 5 boundary pairs checked, no lost contact. The Deep still has five non-overlapping vertical records at 116348 involving 5126, 5131, 5135 and 116351. Sources, offline proof and pre-application review under storage/readings/necro-dk. Engine application queued. No package or bake started. Refresh found only at the next integration. Whole-room appearance and further furnishings remain unverified.

## Independent review 2027-01-01 · b9e01569f80a · Deep layout independent review

- reviewer: Deep layout independent review
- model: Codex
- day: 2027-01-01
- sha: b9e01569f80a
- verdict: land
- check: hand_edits_hold_smoke
- remaining: Whole-room look at 5132, 5133, 80001 and 80003 after the next scheduled package
- source: storage/readings/necro-dk/deep-review.md and pre-review.md
- recorded_by: 01a2ce69-2e48-7ee0-9cab-971303472c6a

## Independent review 2027-01-01 · b9e01569f80a · Deep layout independent review

- reviewer: Deep layout independent review
- model: Codex
- day: 2027-01-01
- sha: b9e01569f80a
- verdict: land
- check: hand_edits_hold_smoke
- remaining: Whole-room look at 5132, 5133, 80001 and 80003 after the next scheduled package
- source: storage/readings/necro-dk/deep-review.md and pre-review.md
- recorded_by: 01a2ce69-2e48-7ee0-9cab-971303472c6a
