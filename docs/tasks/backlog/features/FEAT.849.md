---
id: "FEAT.849"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
verification: {"visual": "Worked dwarven rooms outside the Blue Mountains halls use fitted walls, preserving natural, mixed and Moria interiors"}
topic_plan: "self"
fast_check: "dwarven_hall_smoke"
deep_check: "wall_kits_smoke, ceilings_smoke and western and distant room views"
review: {"reviewer": "codex-sites-review-1228", "model": "Codex high", "day": "2026-12-28", "sha": "b86dc4b5cc60", "verdict": "land", "check": ["dwarven_hall_smoke", "wall_kits_smoke", "side_draw_smoke", "ceilings_smoke"], "source": "storage/ered1228/sites/review.md. Independent static review clear for tests. 160 worked records, 33 frames, no Moria. Visual checks pending.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276", "01a2bbc1-04f9-7e62-a1d6-fc883b73d72b", "Dwarven sites", "dwarf-sites-1228"]
stage: "baking"
branch: "feat/dwarf-sites-1228"
worktree: "mume3d-ered-1228"
stage_note: "package nb5-1228"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-ered-1228", "branch": "feat/dwarf-sites-1228", "started": "2026-12-28T09:35:19Z"}
---

# FEAT.849 — Fit the dwarven kit to smaller dwarven sites beyond the Blue Mountains halls, excluding Moria
## Goal and scope

User on 28 December 2026 in Dwarven Kit

> Start an extra worker to go over smaller places around blue mountains at first and the over the map, which have dwarven origin. Install dwarven kit.
> Not in moria yet though, layout is too much off there.

Build on FEAT.844. Start from the outer Blue Mountains, Lhun and Havens and inspect the other sites across the map. Keep each place's existing layout and masonry. Use the existing wall.kit_table in data/props/wall_kits.json and room.masonry in tools/found_gd/rooms/masonry_rule.gd. Preserve ADR 0074, 0186, 0190 and 0456.

## Topic acceptance

- The fitted kit appears on confirmed worked dwarven interiors in smaller places around the Blue Mountains and elsewhere.
- Keep Moria and uncertain approaches out. Keep natural rock, mines cut into rock, worn details and other cultures intact.

## Acceptance

- Inspect the selected spaces against the descriptions and room kits. Compare worked walls, ceiling and clear openings in a western and a distant hall.
- Recheck that a natural cave, a mixed place's other builders and Moria retain their former appearance.

## Validation

Capture rooms: 735, 119194

dwarven_hall_smoke, wall_kits_smoke and ceilings_smoke. Whole room views after integration.

## Decisions and evidence

Survey current baked room records, layout frames and the room seed. Scope by the existing kits and place table. Evidence in <storage>/ered1228/sites.

## Handoff / resume

Started 28 December 2026. Branch feat/dwarf-sites-1228 from FEAT.844 at 50b1bb4d6d. Independent review, gate and visual check outstanding.

## Implementation

28 December 2026. Branch feat/dwarf-sites-1228 from c0a5c2fc75, commit b86dc4b5cc. Selected 160 worked interiors in 33 additional spaces using the baked layout, room kit records, side meshes and room text. Ten coherent frames and 23 with explicit portable room keys. Shared panels require both faces. Moria, the gate, its uncertain approach, natural rooms and the Blue Mountains mines remain outside. See <storage>/ered1228/sites/coverage.md and evidence.md. Independent review, gate and whole-room views pending with Dwarven Kit lead.

## Independent review 2026-12-28 · b86dc4b5cc60 · codex-sites-review-1228

- reviewer: codex-sites-review-1228
- model: Codex high
- day: 2026-12-28
- sha: b86dc4b5cc60
- verdict: land
- check: dwarven_hall_smoke, wall_kits_smoke, side_draw_smoke, ceilings_smoke
- source: storage/ered1228/sites/review.md. Independent static review clear for tests. 160 worked records, 33 frames, no Moria. Visual checks pending.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276
