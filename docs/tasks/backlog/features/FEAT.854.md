---
id: "FEAT.854"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "Starting totals plus gains minus losses equal current XP and TP through death, level change and reconnect."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.854 — Record per-character sessions and XP and TP rates
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Use existing vitals and session events with timestamps and explicit baselines. Track duration, gains, losses and net separately. Suppress rates for the first minute. No extra requests. Record milestones, allies and deaths using existing readers. Deferred under FEAT.852. User “Write this down as track and tickets, this is not our main profile at the moment.”

Depends on Existing CharVitals and session readers.

## Acceptance

- Starting totals plus gains minus losses equal current XP and TP through death, level change and reconnect.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.
