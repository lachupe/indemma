---
id: "FEAT.831"
kind: "feature"
status: "open"
priority: "P2"
track: "UX & UI track"
area: "feature"
renamed_from: []
owner: "UX & UI review"
verification: {"scenario": "Open the gear in both modes and change a preference, then confirm the full dialog agrees and places rules last"}
topic_plan: "self"
fast_check: "log_settings_smoke checks popup toggles, settings order and rule access"
deep_check: "menu_smoke and window_front_smoke check full dialog access and focus"
review: {"reviewer": "Codex independent review", "day": "2026-12-27", "sha": "ae0487e7c8cc", "verdict": "land", "check": ["log_settings_smoke"], "source": "storage/gear831/review.md and storage/gear831/second.md", "topic": {}, "recorded_by": "01a2b7b3-4165-71c2-9886-4cd176c2f60a"}
implementers: ["01a2b7b3-4165-71c2-9886-4cd176c2f60a", "UX & UI review"]
stage: "handed-over"
branch: "feat/log-gear-831@ae0487e7c8cc"
worktree: "mume3d-log-gear-831"
stage_note: "Official PLEASE LAND request 549711269c11 sent to coordinator. Remote landing gate passed. Verify store on integration checkout before landing. User instruction for this and future handoffs: Always submit official PLEASE LAND."
assignment: {"session": "01a2b7b3-4165-71c2-9886-4cd176c2f60a", "name": "UX & UI review", "machine": "archalpha", "worktree": "mume3d-log-gear-831", "branch": "feat/log-gear-831@ae0487e7c8cc", "started": "2026-12-27T14:10:41Z"}
---

# FEAT.831 — Open quick options from the Log and Transcript gear and put line rules last
## Goal and scope

User, UX & UI review, 2026-12-27. “move all important settings UP, and the lines gagging down below.” “the gear at the log should provide quick access to options, not to a huge dialog window.”

Follow the Room Info gear pattern. Independent of FEAT.830. Preserve ADR 0554 (Ctrl+L and full screen preference), 0565 (automatic command filtering) and 0491 (full window placement). The existing console, transcript and HUD own the settings. WindowFrame owns ui.window_rect.

## Acceptance

- In Log and Transcript, clicking the command gear opens a compact popup beside it within the screen. No large dialog opens on that click.
- Offer immediate toggles for Full screen transcript, Room descriptions, boards and viewed texts, timestamps, own commands and automatic commands. This shortlist is a design proposal from Codex.
- More settings and the Settings menu reach the complete dialog. Put everyday controls before detailed filters and the rules table, including reload, last.
- Both routes use the same preferences. Reopening, switching modes and reloading preserve values. Keep all rule actions.

## Validation

Extend tests/log_settings_smoke.gd to exercise both paths and their order. Check tests/menu_smoke.gd and tests/window_front_smoke.gd for menu and stacking regressions.

## Decisions and evidence

LogSettingsDialog.fill_log currently inserts rules before fill_transcript. The gear and menu currently open the same window. Keep the menu route.

## Handoff / resume

2026-12-27. Implementation on feat/log-gear-831. Verification pending.

## Independent review 2026-12-27 · ae0487e7c8cc · Codex independent review

- reviewer: Codex independent review
- day: 2026-12-27
- sha: ae0487e7c8cc
- verdict: land
- check: log_settings_smoke
- source: storage/gear831/review.md and storage/gear831/second.md
- recorded_by: 01a2b7b3-4165-71c2-9886-4cd176c2f60a

## Gate and handover 2026-12-27

feat/log-gear-831 @ ae0487e7c8cc pushed and reviewed twice. Remote quick_gate --landing PASSED in 92 s, all eight Godot checks passed including log_settings_smoke and hud_track2_smoke. quiet_looks_smoke printed five missing bake data errors. Evidence in storage/rented/results/feat-log-gear-831-1227-144159-2226431/gate. Local handover_check found missing store packs. Claims released. Restore the checkout assets after the freeze before local handover verification.
