---
id: "FIX.1319"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Unloaded-door clearance matches loaded swings without closing ordinary walks"}
topic_plan: "docs/plan/land-improvement-track.md"
fast_check: "cover_plan_smoke"
deep_check: "Compare swing exclusion with and without a live view through CoverClutter.clear_of"
landed: "b57b249707be 2026-12-21"
implementers: ["01a2944b-bd5a-7442-af5b-d60c47aa7963", "Land improvement"]
review: {"reviewer": "Astra, static review", "day": "2026-12-21", "sha": "b57b249707", "verdict": "land", "check": ["cover_plan_smoke"], "source": "<storage>/land698/bush/view-review.md: LAND at 9143982ec8; b57b249707 is the same two-file diff on main", "landed": "b57b249707be 2026-12-21", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1319 — Keep wheat clear of swinging doors before the room view loads
## Goal and scope

Release review of FEAT.704 (Astra on 5db442f6d2, 2026-12-21) found CoverClutter.clear_of uses a plain outdoor walking area for rooms without live views. That area has no reserved swings. A chunk can retain the plan when its room appears. The user asked “Submit all for landing, notify the bake session, that this must be part of the release, even after the tests”. The manual coordinator requested a separate runtime correction after the vegetation tip entered the package.

Fact and owner: ActiveArea.reserve_swing owns the reserved rectangle, using WayRecords for the existing leaf and doorway. CoverClutter.clear_of supplies the area to both planning paths. Preserve the walking rule of ADR 0447 and the existing plain fallback for unrelated rooms.

## Acceptance

- Plan a chunk before the view appears. The full sheaf footprint clears every applicable door sweep in that room. Verify the same sweep with a loaded view.
- Keep low grain on eligible open walks. No dependency on an asynchronously arriving scene node or change to the bake.

## Validation

cover_plan_smoke, active_area_smoke and cover_cells_smoke. Exercise the caller with a real swing and a missing view, then a present view. Check no-view rooms without a matching door.

## Decisions and evidence

Astra flagged the missing view path after the full-reach check passed in isolation. Keep the vegetation package tip frozen as requested by the coordinator.

## Handoff / resume

Updated: 2026-12-21 CET
Commit: baseline 5db442f6d2
Implemented: Pending runtime correction by DeepSeek
Validation: Pending post-package checks
Next action: Review and gate the delta after clearance
Blockers / unverified: Bake in progress, no new tests until clearance.

## Release followup accepted

The manual coordinator accepted 9143982ec8 after package win1300-1221. The targeted 10602 checks passed, then architecture flagged private fixture setup. DeepSeek replaced it with a public getter override. Independent review cleared that change. Final gate 8/8 Godot and 17 Python passed in 83 seconds. See <storage>/tmp/indemma-gate-2696133 and <storage>/land698/bush/view-review.md. Keep the push frozen. Await landing and GPU clearance.

## Independent review 2026-12-21 · b57b249707 · Astra, static review

- reviewer: Astra, static review
- day: 2026-12-21
- sha: b57b249707
- verdict: land
- check: cover_plan_smoke
- source: <storage>/land698/bush/view-review.md: LAND at 9143982ec8; b57b249707 is the same two-file diff on main
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
