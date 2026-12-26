---
id: "PERF.216"
kind: "perf"
status: "done"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/shader-track.md"
verification: {"measurement": "proof216/size_drawn.py newnear unlit Mobile at most 6000", "judgement": "border and water sheets judged against today by the fixer"}
fast_check: "proof216/size_drawn.py"
deep_check: "one drawing run on the rented machine"
landed: "ba8245b462e0 2026-12-26"
implementers: ["fbdd83b1-4529-51e6-b165-46e239402316"]
review: {"reviewer": "independent reviewer a2d67d27d47d424d3 (read only)", "day": "2026-12-26", "sha": "ba8245b462e0", "verdict": "land", "check": ["land_place_smoke", "shader_compile_smoke", "test_land_place.py", "test_land_place_step.py"], "measured": "82,241 instructions before; 5,905 (Mobile), 5,720 (lit, Mobile), 5,662 (Compatibility) on main ca7a9daceb, tools/land_shader_size.py --gate, limit 6,000", "source": "<storage>/topics/shaders-1221/land-painter/land-2-review-late.md", "landed": "ba8245b462e0 2026-12-26", "topic": {}, "recorded_by": "fbdd83b1-4529-51e6-b165-46e239402316"}
closed: "2026-12-26"
---

# PERF.216 — The land painter is the biggest shader left: prepare its patterns offline
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Paving borders and kerbs break by whole stones, not flecks: sheet_border.jpg beside today.
- Still water has its waves back, moving as today's: sheet_waves.jpg beside today.
- The shipped text (contract, cures, spots by map position) is at most 6,000 unlit Mobile: proof216/size_drawn.py.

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

## Request 2026-12-24

The user, 2026-12-24, on 'Land painter (world_terrain_bake): 82,241 instructions, 43 s. It paints the outdoor ground pictures while you play, so every player has to compile it.': "ow, hell. Throw your best agents at it! How may it be so big? You know what to do, you know what we need." Goal: one small shader per picture pass, patterns read from prepared pictures (as PERF.214), no visible loss. Covers PERF.193's outdoor cobbled roads.

## Design chosen 2026-12-24

Decided by Fable (the one judge), from two independent designs: no painter ships. Today's painter moves into the bake unchanged in look and draws place tiles (tone, shares of repeating materials, facts, way offsets); the land's display shader reads them. Gates: 0 painter shaders shipped, land and land_lit 6,000 instructions and 1.0 s each. A look proof at six places comes first and the user sees it before the build. Settles FIX.1642 and FIX.1481 on the same branch. Judgement: <storage>/topics/shaders-1221/land-painter/judgement.md; designs A/design.md and B/design.md, census.md beside it.

## The user 2026-12-24, afternoon

"I am getting lost in the amount of shaders we have to do one and the same thing, it feels like. I also feel like we were talking about this same shader at the very beginning"; then "Well, keep working. Same prio 0. This got to get sane." Names from now on: room floors and land. End state: one shader for room floors, one for land (two close variants each), materials from one shared set of pictures.

## The user on the first pictures 2026-12-24

"The roads lost some darker segments or stains" (overview_live1). The build waits until they are back in the pictures.

## The user's look, 2026-12-25 morning

On four side-by-side pictures of the real game (Bree crossroads, Swanfleet, a Misty Mountains peak, a field near Bree) the user said: "Diagonal fields were also cool. But you can land it like that and fix afterwards". Accepted for the 13:00 bake. Owed afterwards: crop rows run in their own directions again (diagonal, north to south), within the 6,000 limit; the brown wet patches of the Swanfleet; a check that rivers beside a marsh stay blue on the map view. The user also saw that the road into Bree stops short in the picture: the picture used the bake of 12-23, whose data lacks one cell of it; the shipped data has it whole. To be checked on the full trial before the hand-over.

## Independent review 2026-12-25 · 263fdf463c · independent reviewer aa11abc9b993b8f6e (read only)

- reviewer: independent reviewer aa11abc9b993b8f6e (read only)
- day: 2026-12-25
- sha: 263fdf463c
- verdict: land
- check: land_place_smoke, shader_compile_smoke, test_land_place.py
- measured: 82,241 instructions before; 5,905 (Mobile), 5,720 (lit, Mobile), 5,662 (Compatibility) on main ca7a9daceb, tools/land_shader_size.py --gate, limit 6,000
- remaining: Commits after the reviewed one were not reviewed: the store pin, the memo and data-file declaration of step 8n, the tier of warm_kinds_smoke. Old land_place.bin still lies in checkouts.
- source: <storage>/topics/shaders-1221/land-painter/land-2-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · ba8245b462e0 · independent reviewer a2d67d27d47d424d3 (read only)

- reviewer: independent reviewer a2d67d27d47d424d3 (read only)
- day: 2026-12-26
- sha: ba8245b462e0
- verdict: land
- check: land_place_smoke, shader_compile_smoke, test_land_place.py, test_land_place_step.py
- measured: 82,241 instructions before; 5,905 (Mobile), 5,720 (lit, Mobile), 5,662 (Compatibility) on main ca7a9daceb, tools/land_shader_size.py --gate, limit 6,000
- source: <storage>/topics/shaders-1221/land-painter/land-2-review-late.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316
