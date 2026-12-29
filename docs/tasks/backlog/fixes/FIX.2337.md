---
id: "FIX.2337"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/finds_share_smoke.gd and tests/guide_smoke.gd pass; two-column Selections | Explanation layout and default Send/Tickets/Profile ON with auto-examine OFF"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/finds_share_smoke.gd and tests/guide_smoke.gd"
deep_check: "rented.sh gate --landing --add-test=finds_share_smoke.gd --add-test=guide_smoke.gd"
review: {"reviewer": "indemma-reviewer (3ffa46df)", "day": "2026-12-29", "sha": "1de9f20cd5de", "verdict": "land", "check": ["finds_share_smoke", "guide_smoke", "window_place_popup_smoke"], "source": "subagent 3ffa46df-6442-4b7a-a5ff-887aa5975076", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "fix/consent-dialog-split-1229@1de9f20cd5de669ffb7a16ea6c87e9f628f29eff"
worktree: "mume3d-consent-ui"
stage_note: "Consent dialog and guide page redesigned into General info + Selections | Explanation with Send/Tickets/Profile ON and auto-examine OFF by default; reviewed (3ffa46df PASS) and landing-gated"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-consent-ui", "branch": "fix/consent-dialog-split-1229@1de9f20cd5de669ffb7a16ea6c87e9f628f29eff", "started": "2026-12-29T15:49:41Z"}
---

# FIX.2337 — Consent dialog: split into General info + Selections | Explanation, default Send/Tickets/Profile ON and auto-examine OFF
## Goal and scope

Request: User (2026-12-29):
> "The consent dialog is still quite an ass. I it HUGE text wall.
> Split in into 2 sections - selections and info to them, when you click on them.
> Also pull agreement to share profile (on by default)
> And agreement to push tickets (on by default)
> General info
> Selections | explanation"
> "The rest is off to auto examine by default, but on to send"
> "And yes, keep the All on, all of, selection buttons"

Outcome:
- Replace the long scrolling text wall in `DataProgramDialog` (and the Guide's `help_the_map_grow` consent page via shared `DataProgramDialog.ConsentPane`) with a compact 2-section layout: General info at the top, and a side-by-side `Selections | Explanation` split below where clicking any selection or detail item displays its explanation on the right.
- Keep all three action buttons (`Share nothing`, `Share everything`, `Share what I ticked`).
- Default a first-time unasked player's checkboxes to `DataProgramDialog.default_shares()` (Send ON for all 5 discovery kinds, tickets ON, avatar/profile ON; auto-examine OFF for all collector kinds) while keeping `FindsShare.shares` off until the player explicitly confirms.
- Update `tests/finds_share_smoke.gd` and `tests/guide_smoke.gd` to cover the new defaults and topic-click explanation switching.

Depends on: none
Constraints: Preserve existing `DataProgramDialog` and `GuidePageView` public properties (`ticks`, `table`, `contact`, `chosen()`, `nothing_button`, `everything_button`, `chosen_button`); no comments in code; no new `.gd` files requiring `.uid`.

Fact and owner: `src/runtime/hud/data_program_dialog.gd`, `src/runtime/features/finds_share.gd`, `src/runtime/hud/guide/guide_page_view.gd`.

## Acceptance

- Both `DataProgramDialog` and the Guide's consent page display General info above a `Selections | Explanation` two-column layout; clicking any selection or detail item updates the right-hand explanation pane.
- First-time offer starts with Send (rooms, exits, items, creatures, objects), tickets, and avatar/profile ticked ON, and auto-examine ticked OFF.
- Reopening after a saved choice displays the player's actual saved state.
- All three buttons (`Share nothing`, `Share everything`, `Share what I ticked`) remain present and functional.
- `tests/finds_share_smoke.gd`, `tests/guide_smoke.gd`, and `rented.sh gate --landing --add-test=finds_share_smoke.gd --add-test=guide_smoke.gd` pass.

## Validation

- `tests/finds_share_smoke.gd`
- `tests/guide_smoke.gd`
- `rented.sh gate fix/consent-dialog-split-1229 --landing --add-test=finds_share_smoke.gd --add-test=guide_smoke.gd`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-29 16:50 +01:00
Commit: fix/consent-dialog-split-1229 @ 1de9f20cd5de669ffb7a16ea6c87e9f628f29eff
Implemented: Replaced the long text wall in `DataProgramDialog` and the Guide's consent page (`GuidePageView`) with a shared `DataProgramDialog.ConsentPane` (`General info` on top, `Selections | Explanation` two-column split below where clicking any selection or detail item shows its explanation on the right). Defaulted a new unasked player's checkboxes to `default_shares()` (Send ON for all 5 finds, Tickets ON, Avatar & Profile ON; auto-examine OFF) while keeping `FindsShare.shares` off until confirmed and preserving all 3 action buttons (`Share nothing`, `Share everything`, `Share what I ticked`).
Validation: PASS — independent review `3ffa46df` (LAND/PASS at `1de9f20cd5`); `rented.sh gate fix/consent-dialog-split-1229 --landing --add-test=finds_share_smoke.gd --add-test=guide_smoke.gd --add-test=window_place_popup_smoke.gd` PASSED (7/7 Godot smokes incl. `finds_share_smoke`, `guide_smoke`, `window_place_popup_smoke`, `architecture_smoke`; 12/12 Python modules; `gdlint` 0; gate record on arch).
Next action: Coordinator lands `fix/consent-dialog-split-1229 @ 1de9f20cd5de669ffb7a16ea6c87e9f628f29eff`.
Blockers / unverified: none

## Independent review 2026-12-29 · a765232b9157 · indemma-reviewer (3ffa46df)

- reviewer: indemma-reviewer (3ffa46df)
- day: 2026-12-29
- sha: a765232b9157
- verdict: land
- check: finds_share_smoke, guide_smoke, window_place_popup_smoke
- source: subagent 3ffa46df-6442-4b7a-a5ff-887aa5975076
- recorded_by: unregistered

## Independent review 2026-12-29 · 1de9f20cd5de · indemma-reviewer (3ffa46df)

- reviewer: indemma-reviewer (3ffa46df)
- day: 2026-12-29
- sha: 1de9f20cd5de
- verdict: land
- check: finds_share_smoke, guide_smoke, window_place_popup_smoke
- source: subagent 3ffa46df-6442-4b7a-a5ff-887aa5975076
- recorded_by: unregistered
