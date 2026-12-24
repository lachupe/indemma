---
id: "FIX.1659"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
verification: {"scenario": "The path runs through the middle of the opening from both sides"}
topic_plan: "self"
fast_check: "room_materials_smoke"
deep_check: "room_materials_smoke and side_draw_smoke on the baked world"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
review: {"reviewer": "agent a7846d7eff992ca32", "day": "2026-12-24", "sha": "d6ec7546e8", "verdict": "land", "check": ["lane_bend_smoke", "room_materials_smoke"], "source": "storage/topics/feat-633/review-43/claude-1221/review-1659-1224.md", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
stage: "baking"
branch: "fix/fornost-alley-1659-1224"
worktree: "mume3d-alley-1659"
stage_note: "package wide1224h"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-alley-1659", "branch": "fix/fornost-alley-1659-1224", "started": "2026-12-24T16:22:39Z"}
---

# FIX.1659 — Fornost alley (rooms 3894/3918): the doorway opening misses the path, which runs beside it
## Goal and scope

Request: the user, 2026-12-24: 'Create a ticket, assign to house kit session. Continue to landing.' Found by package nb1233's after-bake tests.
Outcome: in Fornost's narrow alley the doorway opening between 3894 and 3918 stands where the path runs. Other openings stay.
Depends on: package nb1233 landing
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 3894 and 3918 the path runs through the middle of the doorway opening, seen from both sides.
- room_materials_smoke passes with the passage's name taken out of its known list, its limit unchanged.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-24

The user, 2026-12-24: 'Create a ticket, assign to house kit session. Continue to landing.' Found by the after-bake tests of package nb1233: tests/room_materials_smoke.gd counts doorway openings that miss their path. Passage 3894/3918 (a narrow alley in Fornost) is one; the path runs beside the opening. The test names it as a known passage until this is fixed; remove the name with the fix. Route: House kit session.

## Note 2026-12-24

Finding so far (no fix yet, fixer window spent on reading). Layout (1223 bake, world2 layout.var, 3894 frame): 3894 rect x -8..8; 3918 rect x -16..0 abuts 3894 south side, shifted one cell west; shared stretch x -8..0. bake/edges/way_sides.centre_windows puts both faces' window at the shared-stretch midpoint (-4 world; ways.json.gz faces a at [-4,-8], b at [4,8], width 2.6). The drawn path rows (layout.var grounds ct/rl) cross 3894 south at its own side centre x=0 and 3918 at its own centre (world -8): both 4 units off the opening, in opposite directions. So the opening follows the shared-stretch midpoint while the path follows each room's own side centre. Unresolved: which of the two should move (path crossing in bake/layout_py/path_rules.record, crossing offset 0 when straight, versus the window) and why the smoke records 3894-3918 as a miss (check_passages half<0 branch) when the faces overlap in the 1223 data; the nb1233 ways.json.gz is not on arch (only the 1223 compare bake), so the miss needs that bake. Next: load nb1233 ways/layout via the rented machine or a kept store, compute passage() overlap for 3894/3918, then change the rule so one owner decides the crossing (way_crossing) for both opening and path.

## Note 2026-12-24

Cause: not the bake. The bake's opening and way_crossing both stand at the middle of the shared stretch. The narrow lane (data/house_kit/street_widths.json) was drawn round its own room's middle by StreetDressing.lane_edge and the floor shader. Same cause for 3894-3918, 3918-3919 and 117664-117665. Cure: StreetDressing.lane_bend()/flank_edge() on the roads' own curve; no bake step needed. 34 lane ends on the map, 7 move: 3918 north and south 4 m, 117665 south 4 m, 117076 north, 117621 east, 117664 north and 117666 south 2 m; the other 27 stay. Follow-up, not fixed here: eight open-country road ends are drawn at the side's middle while the opening stands 2 to 8 m off (3260 north, 3263 north, 4920 west 8 m; 7492 north, 11446 north 5.25 m; 2475 east 5 m; 3506 west 4 m; 8344 north 2 m). Six of them because bake/layout_py/ground_model.py road_records gives rooms off the cell grid no offset; 7492 and 11446 not traced.

## Independent review 2026-12-24 · d6ec7546e8 · agent a7846d7eff992ca32

- reviewer: agent a7846d7eff992ca32
- day: 2026-12-24
- sha: d6ec7546e8
- verdict: land
- check: lane_bend_smoke, room_materials_smoke
- source: storage/topics/feat-633/review-43/claude-1221/review-1659-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Handover 2026-12-24

Branch fix/fornost-alley-1659-1224, reviewed at d6ec7546e8 (LAND), main merged at 46856519b0, landing gate runs. No bake. Clashes with feat/tharbad-streets-1224 in flank_edge: whoever lands second joins both by hand. Left for later: eight open-country road ends drawn 2 to 8 m beside their opening (3260 N, 3263 N, 4920 W, 2475 E, 3506 W, 8344 N, 7492 N, 11446 N).
