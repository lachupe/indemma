---
id: "FIX.1633"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Vegetation"
verification: {"scenario": "Views of a swamp and a river trail show the cattail plant along the borders with no gap"}
topic_plan: "self"
fast_check: "test_side_families and side_draw_smoke"
deep_check: "captures of rooms 112897 and 8081 and frame_cost_probe"
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-24", "sha": "b4da168601", "verdict": "land", "check": ["test_side_families.py", "side_draw_smoke"], "source": "storage/topics/vegetation-1221/review-merge-plants.md", "topic": {}, "recorded_by": "75206043-e4f5-53a8-be5c-65f53e58dfd9"}
implementers: ["17b171e7-3661-40a1-8b39-4734e9f4cfaa", "75206043-e4f5-53a8-be5c-65f53e58dfd9", "Vegetation"]
stage: "baking"
branch: "feat/border-reeds-1224"
worktree: "mume3d"
stage_note: "package nb1224c"
assignment: {"session": "75206043-e4f5-53a8-be5c-65f53e58dfd9", "name": "Vegetation", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/border-reeds-1224", "started": "2026-12-24T20:01:16Z"}
---

# FIX.1633 — Reeds on room borders are flat green blades made in code; draw them as the same reed plant as inside rooms
## Goal and scope

Request: the user, 2026-12-24, via the Graphics session, on "Reeds: flat green blades made in code": "Align with vegetation session"; and "keep performance in mind. We need LODs, we need looks". The Vegetation session owns it.
Outcome: side pieces with mesh `reed` (16,307 rows in 1,328 rooms) draw the same reed plant as inside rooms; the code-made blades are gone.
Depends on: FEAT.113 (branch feat/113-small-plants-b-1224: the plant, its levels, the store record). Related: FEAT.660 (no code-built stand-ins left).
Constraints: ADR 0331 (one variant, drawing only); no colour change; no second height rule.

## Acceptance

- Border reeds are the cattail plant with its mesh levels; no blade tuft is drawn or left in code.
- The densest border room's reed triangles are measured before and after; frame cost shows no clear loss.
- Pictures of a swamp and a river trail show the border without gaps.

## Validation

test_side_families, side_draw_smoke, side_fill_smoke, side_dressing_wood_smoke, stand_ins_smoke, far_levels_smoke, meshy_looks_smoke, scripts_compile_smoke; views of rooms 112897 and 8081 before and after; frame_cost_probe.

## Decisions and evidence

Numbers: <storage>/vegetation-1222/border-reeds.md. The target "near triangles at most 2x" cannot be met: the lowest cattail level is 296 triangles against about 70 for a tuft. Vegetation chose: reduced start, every row drawn, no thinning; the bake's height and width kept.

## Handoff / resume

Updated: 2026-12-24 CET
Commit: 395398c8d6 on feat/border-reeds-1224 (on top of feat/113-small-plants-b-1224 447ae42b40), pushed
Implemented: the side mesh `reed` draws tevy_cattail_clump_sparse from its first lower level; code-made blades removed.
Validation: smokes on the test machine pass except stand_ins_smoke (5 meshy-rivendell-roofs rows; test_model_stand_ins fails on the same files at 447ae42b40); pictures of 112897, 8081, 12037, 7538; frame cost no measurable difference. No gate, no bake, no landing.
Next action: review, then land with FEAT.113.
Blockers / unverified: data/props/side_families.json is an input of bake step 7s, so a landing will count it as bake-affecting. Short reed rows are miniature cattails; a sedge variant for them needs the bake.

## Independent review 2026-12-24 · 395398c8d6 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-24
- sha: 395398c8d6
- verdict: land
- check: test_side_families.py, side_draw_smoke
- source: storage/topics/vegetation-1221/review-border-reeds.md
- recorded_by: 75206043-e4f5-53a8-be5c-65f53e58dfd9

## Review follow-up

The 5.5k to 30k (play) and 83k (close) triangle figures are calculated (rows x level triangles), not measured; the frame probe does not show the rise and shows no frame loss. Bake (rules part 8.5): step 7s runs once, side_pieces outputs stay equal, no game data changes. 17ef906278 adds a test-only assert (the reed family starts at a lower level) on top of the reviewed 395398c8d6; not yet run, the landing gate runs it.

## Independent review 2026-12-24 · b4da168601 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-24
- sha: b4da168601
- verdict: land
- check: test_side_families.py, side_draw_smoke
- source: storage/topics/vegetation-1221/review-merge-plants.md
- recorded_by: 75206043-e4f5-53a8-be5c-65f53e58dfd9
