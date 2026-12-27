---
id: "FEAT.811"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"scenario": "Log hint links and tutorial/Mandos quick actions pass tutorial_offers_smoke, quick_places_smoke, console_lines_smoke"}
worker_size: "small"
topic_plan: "self"
fast_check: "tutorial_offers_smoke"
deep_check: "rented.sh gate"
stage: "in-progress"
branch: "feat/tutorial-log-quick-1227"
worktree: "mume3d-tutorial-log-quick"
stage_note: "Log hint links and tutorial/Mandos quick actions"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-tutorial-log-quick", "branch": "feat/tutorial-log-quick-1227", "started": "2026-12-27T00:51:55Z"}
implementers: ["Small fixes"]
review: {"reviewer": "indemma-reviewer-medium (46257966-5005-44c1-a47d-792562131986)", "model": "inherit", "day": "2026-12-27", "sha": "10137902bd", "verdict": "land", "check": ["tutorial_offers_smoke", "quick_buttons_smoke", "quick_places_smoke", "console_lines_smoke"], "source": "storage/small-fixes-1225/review-tutorial-final.md", "topic": {}, "recorded_by": "unregistered"}
---

# FEAT.811 — First-login, Gandalf tutorial and Halls of Mandos support in Log view and quick actions
## Goal and scope

Request: the user, 2026-12-27 (chat): "For the gandalf tutorial we only need may be some support in log view and quick actions / Not some special windows and extra logic".
Outcome: Highlight and linkify MUME's `# Hint:` / tutorial commands safely in the Log view (`ConsoleHints`), offer temporary quick-action buttons (`TutorialOffers`) for MUME's tutorial prompts, Gandalf quest steps, and Halls of Mandos race-specific pray towns, and ship `Look sign` for Mandos in `data/config/system/places.txt`. No special windows or extra dialogs.
Depends on: none.
Constraints: Ignore `comm`/`echo` tags against spoofing; allowlist `cmd:` links; never clear player `#quick` buttons in `TutorialOffers.clear()`; respect `PkSwitch`; zero new comments beyond `# tier: fast`.

Fact and owner: `src/runtime/features/console_panel.gd` (Log view), `src/runtime/hud/quick_buttons.gd` (quick action bar), `data/config/system/places.txt` (shipped room quick buttons).

## Acceptance

- `# Hint:` headings are emphasized and allowlisted tutorial commands in `#   ...` hints and the pray confirmation prompt become clickable `[url=cmd:...]` links in the Log view without breaking BBCode or firing on `comm`/`echo` lines.
- Temporary quick-action buttons appear for first-login, Gandalf tutorial steps, and the pray confirmation prompt, and clear automatically on completion, room exit, PK mode, or disconnect without touching player `#quick` buttons.
- Entering Halls of Mandos (`10578781` / `4489332`) shows `Look sign` (via `places.txt`) and race-specific pray destination buttons (never Free Peoples towns for Shadow races).

## Validation

- Fast check: `tutorial_offers_smoke`
- Deep check: `rented.sh gate --landing` (`tutorial_offers_smoke`, `quick_buttons_smoke`, `quick_places_smoke`, `console_lines_smoke`, `wave5_ux_smoke`, `scripts_compile_smoke`, `architecture_smoke`)
- Visual look: `tools/tutorial_log_quick_capture.gd` (`01-tutorial-log-quick.png`, `02-mandos-quick.png`).

## Decisions and evidence

- Live log evidence: `keep/mume-logs/tutorial-2026-12-26/tutorial-readable.txt` and `tutorial-full.log`.
- No special windows or extra config files per user direction (2026-12-27).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: pending on `feat/tutorial-log-quick-1227`
Implemented: pending
Validation: pending
Next action: implement `ConsoleHints`, `TutorialOffers`, `places.txt`, `session_controller.gd`, smoke and capture script
Blockers / unverified: none

## Independent review 2026-12-27 · 10137902bd · indemma-reviewer-medium (46257966-5005-44c1-a47d-792562131986)

- reviewer: indemma-reviewer-medium (46257966-5005-44c1-a47d-792562131986)
- model: inherit
- day: 2026-12-27
- sha: 10137902bd
- verdict: land
- check: tutorial_offers_smoke, quick_buttons_smoke, quick_places_smoke, console_lines_smoke
- source: storage/small-fixes-1225/review-tutorial-final.md
- recorded_by: unregistered
