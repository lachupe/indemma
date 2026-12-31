---
id: "FIX.1137"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/geo-baked-1231"
worktree: "mume3d-bf-2143"
stage_note: "W10: geo reads the baked world"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/geo-baked-1231", "started": "2026-12-31T02:33:04Z"}
---

# FIX.1137 — geo_tool's live layout (laid_live) goes with the GD layout stack (bake split batch 4/5)
## Goal and scope

`tools/geo_tool.gd` still lays the map out live: `laid_live()` is the old `HeadlessWorld.load` body on `LayoutPipeline`
(old-code batch 3a kept it, because a fixture bake of the stack took 242-339 s cold against 117 s live). It goes when the
GD layout stack goes (bake split batch 4/5): geo reads the baked world (`HeadlessWorld.load`) or a fixture bake, and
`laid_live()` is deleted.

Fact and owner: none new; the layout is the bake's (Python layout steps).

## Acceptance

- `tools/geo_tool.gd` names no `LayoutPipeline` and has no `laid_live()`.
- geo's report runs on the baked world in a time the user accepts (the fixture bake's warm run was 11 s).

## Validation

The geo smokes in the quick gate; one geo run on the shipped map, its time recorded here.

Named checks: geo_tool_smoke asserts that geo_tool.gd names no LayoutPipeline and has no laid_live(), and runs on the baked world.

## Decisions and evidence

Bake reshaping, 2026-12-14: geo stays live in batch 3a; the review of 3a (80ee42422e) asked that this be tied to batch 4/5.

## Handoff / resume

Updated: 2026-12-14
Commit: none
Implemented: nothing
Validation: none
Next action: in batch 4/5, move geo onto the baked world and delete `laid_live()`.
Blockers / unverified: the GD layout stack removal (batch 4/5)
