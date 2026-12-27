---
id: "FIX.2117"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2af97-804c-7922-99be-aa7a1a71ddcc"
verification: {"test": "cover_plan_smoke passes the swing and sheaf checks with a built room"}
topic_plan: "self"
fast_check: "cover_plan_smoke"
deep_check: "Verify clearance before and after the room view is built"
stage: "in-progress"
branch: "fix/cover-view-1227"
worktree: "mume3d-coverview1227"
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-coverview1227", "branch": "fix/cover-view-1227", "started": "2026-12-27T20:42:49Z"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
review: {"reviewer": "cvfinal", "model": "gpt-6-luna", "day": "2026-12-27", "sha": "e4af176a757b", "verdict": "land", "check": ["cover_plan_smoke"], "source": "<storage>/trees794/stone/cv2.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
---

# FIX.2117 — Build the cover clearance test room with its stored door swing facts
## Goal and scope

The coordinator requested this isolated repair on the board in cdaafb7ec07c. The user asked for the grass and rocks to continue. Their check exposed a test fixture that predates the built facts introduced by FIX.2023.

## Acceptance

- Give the test view the same door swing facts as the production view. Preserve each clearance check and runtime behaviour.

## Validation

cover_plan_smoke

## Decisions and evidence

The missing room still reads its catalogue. The completed room now consults its saved facts. The previous mock only provided a catalogue.

## Independent review 2026-12-27 · e4af176a757b · cvfinal

- reviewer: cvfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: e4af176a757b
- verdict: land
- check: cover_plan_smoke
- source: <storage>/trees794/stone/cv2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc
