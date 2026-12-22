---
id: "FIX.240"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.240"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.240 — Escape closes older dialogs before a newer split scrollback
## Goal and scope

The user, 2026-10-17, checking FEAT.57: "escape does not stop scroll back, it first closes the dialogs. Even if the
dialogs were opened before scrollback started."

Today (FEAT.57 decision 8, CommandRunner.escape_contexts()): newest dialog, then the split, then Play escape. Wanted:
newest first across both: the split scrollback counts as opened when it opens (scrolled back in the Log, the Transcript
or the reader), so Escape closes whichever of the split and the open dialogs came last, then the next, in reverse
opening order (as DialogStack does for dialogs, FIX.233).

## Acceptance

- Dialog open, then scroll back: Escape closes the split first (back to live), the next Escape the dialog.
- Scroll back, then open a dialog: Escape closes the dialog first, then the split.

## Validation

log_settings_smoke / input_layer_smoke cases for both orders; quick gate.

## Decisions and evidence

- Closed 2026-10-25 by test: log_settings_smoke and input_layer_smoke (Escape closes the newest of split and dialog first, in both orders), fast tier passed on 9bbb62649.

Recorded in the feature discussion session, 2026-10-17; supersedes the order in FEAT.57 decision 8.

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree mume3d-ui-fixes); gate and SHA in the
coordinator handoff. What changed: the split scrollback is stamped on the dialogs' opening count when it opens
(`ConsolePanel.split_opened`, `DialogStack.next()`/`opened_at()`); `CommandRunner.escape_contexts()` closes the split
when it is newer than the top dialog (or none is open), else the dialog: newest first across both.
Validation: log_settings_smoke (dialog then split: split first, then dialog; split then dialog: dialog first, then split),
input_layer_smoke.
