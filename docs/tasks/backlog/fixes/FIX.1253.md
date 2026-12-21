---
id: "FIX.1253"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "loading_panel_let_in_hidden_smoke fails with the pre-0429 visibility line and passes on the branch"}
topic_plan: "self"
fast_check: "loading_panel_let_in_hidden_smoke"
deep_check: "none: only the panel's refresh shows the button, and the smoke drives it in every warm-up state"
landed: "53df4db8efe3 2026-12-19"
proven: "082ce14ec161 2026-12-19 loading_panel_let_in_hidden_smoke"
proof_landing: "53df4db8efe3 2026-12-19"
stage: "live"
branch: "claude/fix-1258-1253-tools-d83c68@a29da9856d373d4a3db95d2089ff308e3ae7a00b"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1253"
---

# FIX.1253 — A test keeps the hidden LET ME IN button hidden (ADR 0429)
## Goal and scope

Request: the review of perf/hide-let-me-in-1217 (2026-12-18, <storage>/reviews/hide-let-me-in-1217.md, note 3), filed at the Coordinator's word: no test guards that the LET ME IN button stays hidden. The user, 2026-12-17: "Disable the LET ME IN button, just hide it." (ADR 0429).
Outcome: a smoke builds the loading panel in each warm-up state (warming, offered, settled) and checks the button is never visible. Excluded: removing the let-in path (the user: "just hide it").
Depends on: PERF.132, ADR 0429 (branch perf/hide-let-me-in-1217).
Constraints: ADR 0429; tests guard rules, not wording.

Fact and owner: none.

## Acceptance

- A smoke fails if the loading panel ever shows the LET ME IN button.

## Validation

Smoke: loading_panel_let_in_hidden_smoke (fast tier).

## Decisions and evidence

Filed 2026-12-18 by mume-59 from the review note.

2026-12-19 (worker of the Laptop stabilization session): tests/loading_panel_let_in_hidden_smoke.gd drives the panel while warming, offered, in play, with Details open and settled, with a warm-up offering LET ME IN, and checks the panel holds its one LET ME IN button and never shows it. With the pre-0429 line put back it failed in the three offered states. Review: PASS WITH NITS, nits done.

## Handoff / resume

Updated: 2026-12-19 UTC
Commit: claude/fix-1258-1253-tools-d83c68 @ a29da9856d373d4a3db95d2089ff308e3ae7a00b
Implemented: loading_panel_let_in_hidden_smoke
Validation: quick_gate PASSED in 337 s on the test machine at a29da9856d; handover_check ok
Next action: the coordinator lands it (PLEASE LAND, board message 5bf9f9533a45); no bake.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-19. Handed over at a29da9856d; the message names no separate SHA for the review. It contains the landed commit 53df4db8ef. Verdict: PASS WITH NITS, nits done in the tip. Original: status board, message 5bf9f9533a45, from FIX.1258 + FIX.1253.
