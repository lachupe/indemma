---
id: "PERF.270"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Identify which preparation stage overlaps the observed disk wait without changing readiness."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "frame_budget_smoke and room_tiles_smoke with balanced and disabled scopes"
deep_check: "Compare laptop startup first room fill with swap, disk reads, frame duration and stage timing"
---

# PERF.270 — Explain disk waits during the first room fill and split setup from worker dispatch
## Goal and scope

The user asked on 27 Dec “Possibly also study again the room sides preparation step during loading. It take like a few minutes”
The long stage on the laptop is Room floors. Trace the first fill, keeping all models and rooms ready before Play under ADR 0469. Keep scheduling with PERF.228 and admission timing with PERF.269.

## Acceptance

- Identify first access to the room store, grouping, dispatch, shell and piece setup and wall facts scheduling separately. Record elapsed, thread time and disk reads when available.
- Preserve the frame budget, ordering and non-diagnostic path. Keep time blocked distinct from disk bytes. Do not assign paging from an elapsed timer.

## Validation

Run frame_budget_smoke and room_tiles_smoke. Compare INDEMMA_FRAME_DETAIL=1 on the laptop with the historical stall, including swap and first frame through settlement.

## Decisions and evidence

Arch storage/topics/crowd-native-1227/prod/sideload.md. At least 24.871 s of disk wait overlapped the 38.272 s first room fill on 27 Dec. On 26 Dec, Room floors was the last stage for 158.598 s. Compare props and dressing after identifying the initial wait.

## Handoff / resume

Performance neighbours owns the first fill breakdown. Performance owns group priority and laptop scheduling.
