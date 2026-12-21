---
id: "FEAT.704"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2944b-bd5a-7442-af5b-d60c47aa7963"
verification: {"visual": "Fuller meadow, knee-height wheat across walks and irregular shrub silhouettes"}
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "cover_plan_smoke and ground_field_window_smoke"
deep_check: "Compare 2226, 2234, planted edges and bush lineup"
implementers: ["01a2944b-bd5a-7442-af5b-d60c47aa7963"]
stage: "baking"
branch: "feat/shire-meadow-698"
worktree: "mume3d"
stage_note: "package win1300-1221"
assignment: {"session": "01a2944b-bd5a-7442-af5b-d60c47aa7963", "name": "01a2944b-bd5a-7442-af5b-d60c47aa7963", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/shire-meadow-698", "started": "2026-12-21T01:05:03Z"}
---

# FEAT.704 — Shire release vegetation — fuller meadow, knee-high grain on walks and leafy shrubs
## Goal and scope

The user on 2026-12-21 asked “Submit all for landing, notify the bake session, that this must be part of the release, even after the tests”. Include all six vegetation commits from the meadow (FEAT.698) and farmland (FEAT.700) prototypes. Their wider terrain, orchard and valley comparisons remain separate. The user allowed “Up to the knee is ok.” on open grain walks. Follow ADRs 0067, 0431 and 0447.

Fact and owner: land.growth and cover.edge_pull remain baked inputs. CoverSettle consumes the existing cover and painted routes. CoverPlan and CoverClutter draw the grass and wheat. NatureMeshes.bush_mesh builds cached green shrub detail. Cover codecs share the existing generator. No map changes.

## Acceptance

- Short grass fills ordinary meadow walks and stays off marked roads. Grain crosses open walks at knee height while leaving marked ways visible. Preserve plough and sparse land.
- Three green bush roles have uneven crowns and close leaf sprays. Keep reduced and far rendering and existing clearance.

## Validation

cover_plan_smoke, ground_field_window_smoke, cover_cells_smoke and active_area_smoke. Compare 2226 and 2234 with the adjacent fields, plough and waste. Inspect the bush lineup at fixed lighting.

## Decisions and evidence

DeepSeek V4.1 Flash implemented all six commits. Independent static review cleared grass, wheat and shrubs after corrections. The user on the wheat comparison said “This looks great.” See the source tickets for timing caveats, images and known fixture messages. Release inclusion requested explicitly.

## Handoff / resume

Updated: 2026-12-21 CET
Commit: 26a8a441ed before release merge
Implemented: six meadow, crop and shrub commits
Validation: 13854 focused checks premerge and twelve views in <storage>/land698/bush/after
Next action: Gate on release main and submit to manual coordinator
Blockers / unverified: Dedicated bush comparison and combined travel cost pending.

## Release comparison sites

Capture rooms: 2226 2234 2230 2239 2229 2240
