---
id: "FEAT.853"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "Standalone XP gain"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "A confirmed increase shows +X xp once and fades without shifting or covering controls. Login, reconnect, character changes, repeated snapshots, TP alone and losses produce no gain."}
topic_plan: "docs/plan/player-statistics.md"
review: {"reviewer": "flashhigh", "model": "Codex high", "day": "2026-12-28", "sha": "c617fd77e4", "verdict": "land", "check": ["status_line_smoke", "hud_lower_right_smoke", "char_moments_smoke", "session_readers_smoke", "session_lifecycle_smoke"], "source": "storage/readings/indemma-info/flash/high.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "Standalone XP gain", "flash"]
stage: "handed-over"
branch: "feat/xp-flash-1228@c617fd77e4"
worktree: "mume3d-xpflash"
stage_note: "21/21 passed on Arch including XP fade, session switches, inventory and loot. Initial preview seen, spacing widened and measured. Live play not tested."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "Standalone XP gain", "machine": "archalpha", "worktree": "mume3d-xpflash", "branch": "feat/xp-flash-1228@c617fd77e4", "started": "2026-12-28T11:10:11Z"}
---

# FEAT.853 — Show the latest XP gain below the XP and TP bars
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Standalone HUD improvement. Read CharVitals through the existing session path. Combine positive deltas within 500 ms, then replace the last label for a new burst. Hold two seconds and fade over three. Use the actual XP delta without inferring a kill. No new commands, storage or protocol layer. Check narrow layouts, open stat peek and held inputs. Approved separately from FEAT.852. User proposal “Shall we may be add showing latest xp gain in the stat panel right below xp and tp panel? Small number +X xp and slowly fading away? Using their trick”

Uses the existing session readers. No dependency on session recording.

## Acceptance

- A confirmed increase shows +X xp once and fades without shifting or covering controls. Login, reconnect, character changes, repeated snapshots, TP alone and losses produce no gain.
- Place the settings directly under variables and above the combat figures. Hide normal or unknown alertness. Separate the visible settings and keep the purse clear of the gain at narrow widths.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Approved separately on 2026-12-28. See stage and review records for the current build.

## Approved standalone HUD change

User “Place mood (and i gues salertness) and spell casting on top of the panel, right below variables then. space them properly” and “Yes, do this a stand alone improvement. The rest goes into tickets”. Only this ticket active. Keep other statistics work deferred.

## Alertness decision 2026-12-28

User “Show alertness, when it is not normal”. Supersedes October temporary removal. Hide unknown or normal values and show the reported non-normal word beside mood and casting.

## Independent review 2026-12-28 · c617fd77e4 · flashhigh

- reviewer: flashhigh
- model: Codex high
- day: 2026-12-28
- sha: c617fd77e4
- verdict: land
- check: status_line_smoke, hud_lower_right_smoke, char_moments_smoke, session_readers_smoke, session_lifecycle_smoke
- source: storage/readings/indemma-info/flash/high.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
