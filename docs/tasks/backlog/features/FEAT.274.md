---
id: "FEAT.274"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Caves"
stage: "in-progress"
branch: "feat/model-evidence-274"
worktree: "mume3d"
stage_note: "First slice. Trace and unify entrance and in-place building evidence before stock defaults. Freeze active."
assignment: {"session": "01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "name": "Caves", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/model-evidence-274", "started": "2026-12-20T21:47:02Z"}
---

# FEAT.274 — S1 Words-first look resolver: one order for every look choice (room name, room words, instance reading, door name, culture, terrain fallback)

## Goal and scope

S1 Words-first look resolver. Root found on the user's walk: a COARSE CATEGORY picks a stock piece before the room's own words are read, and the stock piece is drawn as if it were right (INDOORS -> house, culture mannish -> town house, shown portal -> arch, door kind plank -> grey slab, instance -> one stock model).

One order for every look choice: room name > room words > instance reading (type/culture/state/parts) > door name > culture > terrain/category fallback. Fallbacks only when nothing above speaks. This is the source-level fix of the classes in FIX.482-FIX.485 (Principle 1: remove the class at its source).

## Acceptance

- One resolver API used by every look choice (floor, walls, way-in, instance icon); the old per-category paths deleted, not kept beside it.
- A contract test forbids a category deciding a look when a higher source names something else; counts from FEAT.275 fall.

## Validation

Contract test + `tools/quick_gate.sh`; start with the 5 known cases (17827, 12864, 12742, 12780, 12998).

## Decisions and evidence

Evidence: FIX.482 (17827, 217 rooms), FIX.484 (12864), FIX.485 (12742), FIX.483 (12780, 13351, 12998). Source: HANDOVER-2026-11-13, systematic findings S1. Design first (Opus), then slices.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: design the resolver order against the current look code; slice by look family
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main
