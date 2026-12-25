---
id: "FEAT.506"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.506 — Two report kinds with their own buttons: a bug ticket (engine errors, game and setup versions, system info, driver versions, hardware; the player sees the list before sending) and a change request (software version only)
## Goal and scope

A player files either of two kinds of report, each from its own button (ADR 0250):
- a bug ticket: the player's words, plus the run's engine errors with file and line (ErrorRing), the game's and setup's
  versions and the system report (SystemReport: OS, processor, memory, display server, graphics card, driver and renderer,
  screen), all redacted; the player sees the list of what it will send before sending it, and can cancel;
- a change request (today's #createticket): the request and the client's version only.

The user, 2026-12-04, relayed by the coordinator, verbatim: "Yes, plus attach the game version (setup versions), useful
system information, drivers version, hardware. Though. We probably need different buttons and different types of tickets -
bugticket, which collects all this info and changerequest, which may be good off with just software version."

Done in FEAT.505 slice 5b (branch feat/505b-logger-ring): the request's `kind` (MapeditRequest.KIND_BUG / KIND_CHANGE,
default change), `attach_bug_report()` (bug only), src/runtime/core/system_report.gd, the consent sentence in
data_program_dialog.gd SENT. Not done: no way for a player to file a bug ticket yet.

Fact and owner: report.engine_errors (src/runtime/core/error_ring.gd), report.system_info
(src/runtime/core/system_report.gd:collect); the kind is MapeditRequest's.

Slices:
1. A bug-ticket entry beside the report flag's (FEAT.463 menu entry and a `#bugticket TEXT` typed line) that files
   `kind: "bug"` through MapeditRequest.submit(); the change request keeps #createticket and its flag.
2. The preview: before a bug ticket is queued, a dialog lists what it carries (the words, the rooms, the versions, the system
   report's fields, the engine errors' count and their lines) with Send and Cancel, like RequestPictureDialog asks for the
   picture.
3. Intake: tools/mapedit_inbox.py files a bug ticket as a FIX (kind bug) and a change request as a MAPEDIT, and shows the
   system report and the errors in their own sections.

## Acceptance

- Two buttons (or entries) with their own names; a change request carries no `system` and no `engine_errors`.
- A bug ticket shows the player its list before anything is queued; Cancel queues nothing.
- What the dialog lists is exactly what the request carries (a test builds one and compares).
- Intake files the two kinds as different ticket kinds.

## Validation

tools/quick_gate.sh with tests/error_ring_smoke.gd, tests/mapedit_request_smoke.gd and a new smoke for the preview dialog;
tests/test_mapedit_inbox.py for intake. A live bug ticket through the Worker once (skill indemma-live-play, on the user's word).

## Decisions and evidence

ADR 0250 (the user's decision above). The consent text already names what a bug ticket sends (FEAT.505 slice 5b).

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none (the base is on feat/505b-logger-ring)
Implemented: nothing of this ticket's slices
Validation: none
Next action: slice 1 after feat/505b-logger-ring lands
Blockers / unverified: none

## Carried over from FEAT.560 (2026-12-21)

Filed on the user's word (2026-12-08). Keep: kind (bug, idea, map; idea is new here); a record kind `feedback` with size limits and rate limits per install id; optional screenshot. Depends on FEAT.559 (credit name) and FEAT.561 (the player sees the result).

## Refresh 2026-12-22

Ready: feat/505b-logger-ring is on main (a04f891a71, 2026-12-04). Start with slice 1. `KIND_BUG` in src/runtime/features/edit/mapedit_request.gd has no caller in the game yet, so what F11 filed as a "bug report" went out as a change request.

## Dependency taken from this record's own text, the player feedback kind (2026-12-25)

Depends on: FEAT.559, FEAT.561

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
