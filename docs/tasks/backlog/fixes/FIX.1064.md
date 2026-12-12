---
id: "FIX.1064"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e74d33b608f9 2026-12-11"
stage: "shots"
branch: "fix/1064-dialog-examine"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1064 — Examining a mob from the dialog options writes its full equipment output into the log transcript
## Goal and scope

The user, 2026-12-10, from their install 86c4c606 (request 047028afde1d672d218c1004753d927b, The Crown of Arnor Inn 3926), verbatim:
"Why is full equipment output for two mobs i examined using dialog options in the log trasnscript?"

Examining a mob through the client's dialog options sends a command whose whole answer (the equipment listing) lands in the log transcript, where the player did not type it. Decide where a dialog's own command output belongs (the dialog that asked, not the transcript), one rule for every dialog command. No picture.

Fact and owner: `console.dialog_reply`, `QuietRead.ask()` in `src/runtime/session/quiet_read.gd`. MMapper
owns capture and terminal visibility. The details dialog consumes the matching reply and the equipment package.

## Acceptance

- An examine from a dialog option shows its answer where it was asked, not as full output in the log transcript.
- A rule test sends each dialog command kind and checks the transcript.

## Validation

quick_gate; the related smoke.

## Decisions and evidence

- 2026-12-11, Bug Fixes session: filed from the user's request (intake).
- 2026-12-11, FIX.1064: figure-menu and figure-card Examine use the existing window request path
  (`MMapper.Input.Quiet`). The normal input path remains for typed Examine and explicit gameplay actions.
  The existing MMapper allowlist accepts Examine and refuses Consider as a quiet command.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: Uncommitted on `fix/1064-dialog-examine`. The worktree Git index is read-only. Dirty paths are
`src/runtime/app/session_controller.gd`, `src/runtime/hud/{examine_popup,thing_card}.gd`,
`tests/{dialog_transcript,examine_popup,quiet_looks,thing_card}_smoke.gd`,
`tests/dialog_transcript_smoke.gd.uid`, `docs/contracts/facts.json`, `docs/current/session-and-protocol.md` and this ticket.
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: Both UI Examine entry points use the same quiet request. The details dialog renders the matching
reply's condition and prose alongside the structured equipment. The player can still type the same command and see
its public reply. Collector looks keep their existing behavior.
Validation: `tools/facts.py check`, `tools/task_index.py check`, the `test_auto_gate_contract` and
`test_session_readers_root` Python tests, and `git diff --check` cover the working tree. Godot and the gate are pending.
Next action: Run `tests/dialog_transcript_smoke.gd` and the quick gate from a writable checkout.
Blockers / unverified: The smoke uses synthetic MMapper frames. Live Examine output classification remains unverified.
Routing the Consider verdict privately requires MMapper support. Reserving an ADR number requires a push to origin,
so the decision is recorded here and in the protocol documentation for this handoff.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (e74d33b608 2026-12-11 A dialog's examine asks MUME quietly: its reply goes to the details di); not re-verified by picture.
