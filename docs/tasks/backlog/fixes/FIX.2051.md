---
id: "FIX.2051"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "01a2af97-804c-7922-99be-aa7a1a71ddcc"
worker_size: "medium"
requests: ["FEAT.736"]
verification: {"visual": "Garden grassy inside, soft boundary, intact grain next door"}
topic_plan: "self"
fast_check: "shared crop extent regression"
deep_check: "actual game showing both plots"
review: {"reviewer": "gardenfinal", "model": "gpt-6-luna", "day": "2026-12-27", "sha": "2e53539cf55b", "verdict": "land", "check": ["cover_plan_smoke", "test_cover_field.py"], "source": "<storage>/trees794/garden/review2.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
stage: "handed-over"
branch: "fix/garden-2051@95fa617f8b"
worktree: "mume3d-garden2051"
stage_note: "Both reviews LAND. Gate passed on vast-9950x, 10 Godot, 42 Python modules. Capture Rose Garden rows and eyes after bake."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-garden2051", "branch": "fix/garden-2051@95fa617f8b", "started": "2026-12-27T13:41:53Z"}
---

# FIX.2051 — Keep crop rows and sheaves on their own side of a shared land cell in the Rose Garden
## Goal and scope

Request from the user on 2026-12-27. “Can we see it with proper grass between the rows?” and “Though, this sharing of growth was also the concept - cells share, to make it less square”.
Outcome is a grassy garden beside a working field. Preserve room layout and natural sharing per ADR 0498.
Capture rooms: 116170, 14337

## Acceptance

- Show grass under and between the two rows of wild roses, with no crop rows or stooks crossing the garden.
- Keep neighbouring barley and oats in the cultivated plot. Preserve the existing transition between natural ground types.
- Derive the cultivated footprint from shared layout data without room IDs in the code.

## Validation

Test shared land with adjacent cultivated and grassy rooms. Inspect both halves of the cell in one game capture.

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

## Request link 2026-12-27

Found in game preview. data/overlays/layout_hand.json splits the cell between Rose Garden 116170 (west) and Fields of Hay, Barley and Oats 14337 (east). data/world/cover.json gives 116170 grass 1.0 but no cell. 14337 owns all [682,420] at crop_grain. Respect actual bounds for texture and cover props, including sheaves. Preserve room layout and nearby crops. Evidence in <storage>/trees794/live/garden.md and shots/rose_close.png.

## Note 2026-12-27

User: “Yes, please fix the Rose Garden too. Can we see it with proper grass between the rows? And check what the laptop says about the new bushes. Keep working! Though, this sharing of growth was also the concept - cells share, to make it less square”. Preserve shared growth and soft transitions. Keep deliberate rows and sheaves on the grain side.

## Note 2026-12-27

Capture rooms: 116170, 14337

## Expected bake impact

Compared to the shrub branch, 5, 7 and 7s reread cover_stage and should emit equal data. 7c (~55 s full) keeps cover.bin and cover.json equal, adds sparse plots in world.json and world.var and changes affected ground_field tiles. 8f (~368–1055 s full) redraws affected land_place and far levels. Cache inputs outside these plots stay the same. The stacked shrubs also wake 3, 3l, 3r, 8, 8t, people and world. Check elapsed times and differences on the carrying bake.

## Independent review 2026-12-27 · 2e53539cf55b · gardenfinal

- reviewer: gardenfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: 2e53539cf55b
- verdict: land
- check: cover_plan_smoke, test_cover_field.py
- source: <storage>/trees794/garden/review2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Requested post-landing views

User on 2026-12-27: “Keep working! Let's see the Rose Garden in the actual game once it lands. And check what the laptop says about the bushes.” Capture both garden views after the carrying release with wild roses from the baked world. At 1920x1080 high preset, #hour 11 #weather clear #goto 116170, #cam orbit 0 0.98 16 then #cam eyes 0 -0.07. Check living grass, intact adjoining field 14337 and visible soft edge. Continue model frequency review while the bake is pending.
