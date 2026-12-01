---
id: "FIX.141"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.141"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1328-1330"
stage: "shots"
stage_note: "landed on main: b216fc366 (2026-10-13) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.141 Renting turns the filtered Log into a full transcript

## Current triage

Checked 2026-10-13 (claude/log-climb-fixes, off main 1e00b9c7); the client side holds the acceptance and is now
pinned by tests/log_rent_smoke.gd (10 checks green, headless). What was verified:

- The compact view's mode is `ConsolePanel.show_wanted()`: the "log" tab while `log_wanted` (MMapper ranks lines,
  `ImportantLog.available()`, Session.State `log` >= 1) and the reader is closed, Main otherwise. A rent does not
  touch it: `SessionController.leave_game()` ("rented") and `return_to_game()` write a notice and the away room
  panel, never the console's channel; `explorer.forget_observed()` forgets the room, not the console.
- MMapper always says `log: 1` in Session.State (`makeSessionState()`, FrontendMessages.cpp:309, unconditional
  since 6c4bb5eb and pinned by tests/TestFrontend.cpp:2982), so `available()` stays true across a rent and the
  filtered mode survives it, as tests/log_rent_smoke.gd now holds (rent, the menu that follows it, playing again,
  and a ranked line arriving while away).
- The one path that still shows the full stream is the designed one (the spec's section 37 and
  ImportantLog's header): no `log` in Session.State, or the link lost -- "so nothing is lost". log_hookup_smoke
  pins it; log_rent_smoke.gd pins the Log's return with the next connection's state.

Not reproduced: the live 2026-10-11 session's flip itself. With the MMapper contract as it stands the client
cannot flip the compact view at a rent. A live recheck against the same MMapper build the user ran is the
outstanding acceptance (a capture or a replay of the rent's frames would say which Session.State arrived). Left
alone on purpose: the account select does not come up after a rent (AccountScreen.update_visible() wants
`game` "menu", while MMapper keeps "rented" at the menu it follows, spec's Session.State `game`); it is a
separate defect and is not this one.

Evidence: ["TODO.md:1328 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1328–1330

- **FIX.141 Renting turns the filtered Log into a full transcript** *user report, live play, 2026-10-11*.
  After renting, the Log became Transcript and all messages appeared. Preserve the Log's filtered mode across
  rent/session transitions; keep the full transcript separate. See also 9.7b.
