---
id: "FIX.237"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.237"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.237 — Details dialog's examine reply fills the Log
## Goal and scope

The user, 2026-10-17, testing FEAT.58 in main: "all examine lines end up in the log ... I thought they are skipped",
with a Log showing the whole reply of right-click examines (description, condition line, "X is using:" and every
`<worn on ...>` row).

Cause: only the client's own background looks are kept out of the Log (AutoCommands.expect_reply()/swallows(),
src/runtime/session/auto_commands.gd); the examine sent by the details dialog (ThingCard.examine_dialog(), ExaminePopup) counts
as the player's own and is shown like a typed one.

Decided (the user, 2026-10-17): the dialog's examine is treated like an automatic look: its reply is kept out of the
Log (not off the Transcript/Main), and one muted line is written, "· examining a little girl (auto: details dialog)"
(a new AutoCommands source, listed in the Log & Transcript settings' per-source switches). An `examine` the player
types on the command line stays in the Log as now.

## Acceptance

- Right-click examine: the Log gets the one muted line, not the reply; the Transcript keeps the reply; the dialog fills
  as before.
- A typed `examine x` still shows its reply in the Log.
- Lines arriving in the middle of the reply (someone arriving, the moon rising) stay in the Log.

## Validation

examine_popup_smoke / log_hookup_smoke cases for both; quick gate.

## Decisions and evidence

- Closed 2026-10-25 by test: quiet_looks_smoke (the details dialog's examine writes one muted line and its reply stays out of the Log; the Transcript keeps it; a typed examine stays in the Log), fast tier passed on 9bbb62649.

Recorded in the feature discussion session, 2026-10-17.

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree mume3d-ui-fixes); gate and SHA in the
coordinator handoff. What changed: `ThingCard.examine_dialog()` (the right-click's examine) now notes it as an automatic look:
`Contexts.Commands.note_auto_look()` -> `AutoCommands.note_look()`: one muted line "· examining <name> (auto: details
dialog)" and the reply kept out of the Log as the collector's (`expect_reply()`/`swallows()`), the Transcript and the
dialog untouched. New source `AutoCommands.SOURCE_DETAILS` ("details dialog") is in SOURCES, so the Log & Transcript
settings list its switch. A typed `examine`, and Examine pressed on the thing card, stay the player's own.
Validation: quiet_looks_smoke (one line, reply not in the Log, Transcript keeps it, a world line in the middle stays,
the dialog fills).
