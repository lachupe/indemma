---
id: "FIX.1421"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A failed save in Line fate leaves the earlier rule standing and working; a good edit leaves one rule"}
topic_plan: "self"
fast_check: "the ticket's new headless test"
deep_check: "tests/client_settings_smoke.gd"
---

# FIX.1421 — Line fate: an edit writes the new rule before the old one goes
## Goal and scope

Request: the user, 2026-12-22: "Review all older dialogs, look for bad design, UI style not compatible with, for example Settings." Found by that review, by reading.

`LineFateDialog.save()` drops the rule being edited before the new one is written. When writing fails, the player reads "Not saved" and
the old rule is gone too.

Outcome: a failed save leaves the old rule as it was. The new rule is written first, or both changes go in one write.
Out of scope: the window's redesign.

## Acceptance

- With a save that fails, at the first line or a later one, the earlier rule still stands and works.
- A successful edit leaves one rule, not two.

## Validation

A headless test whose save_rule fails at the first and at the second line.

## Decisions and evidence

`<storage>/topics/ux-review-1221/dialogs-review.md`, section 4; checked again in the code at f8f05de054 by the UX session.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build
Blockers / unverified: none
