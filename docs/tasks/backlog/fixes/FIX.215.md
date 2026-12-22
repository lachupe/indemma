---
id: "FIX.215"
kind: "fix"
status: "done"
priority: "P1"
area: "fix/log"
legacy_id: "FIX.215"
owner: "unassigned"
closed: "2026-11-11"
---

# FIX.215 — Every line starts clean: end lines at GA and strip glued prompts before Line rules

## Triage 2026-10-29

Reopened 2026-10-29, re-scoped. The user, 2026-10-29, on the MMapper work this record reports as built: "no commits anywhere lying around". It exists in no MMapper ref (audit TR-6/C2-7: the commit is not a valid object, the branch is gone, `git log --all -S` finds nothing). Built and on main (the client half): ConsolePanel ends Main's line at each go-ahead, LineStart.clean() (src/runtime/session/gags/line_start.gd) takes glued prompts off, tests/line_assembly_smoke.gd. Left: the MMapper half to redo (the inserted-newline decision as `PromptNewlines` with `TestProxy::promptNewlinesTest`; MMapper branch claude/prompt-newline-test is gone), and the live check of when MUME sends no go-ahead.

## Triage 2026-11-11

The 2026-10-29 audit was wrong about the MMapper half: the commit "Proxy: the newline inserted after a prompt in
PromptNewlines, with a unit test (mume3d FIX.215)" is in MMapper `mume3d` (an ancestor of the `MMapper:` commit in the
hand-over), with `src/proxy/PromptNewlines.h` and `TestProxy::promptNewlinesTest`; the move out of proxy.cpp is
verbatim. Checked on the test machine at that commit:
`TestProxy` 8 passed, `promptNewlinesTest` among them (QT_QPA_PLATFORM=offscreen). Nothing to redo. The live check is
below. All four acceptance points are met.

## Goal and scope

The user, 2026-10-15 (grilling session). The client's Line rules (Gags) match from line start, so every line must really start at its start.
See the Lines section of [the play-readiness spec](../../play-readiness/spec.md). Owned: the client's
line assembly for the Log (src/session, src/hud/console_panel.gd as needed) and an MMapper unit test.

## Acceptance

- A line after a prompt starts at line start in the client whether or not MMapper's `"\n"` chunk arrives.
- A prompt glued to the front of a line (no GA) is stripped before Line rules see it; the Transcript keeps the raw text.
- MMapper unit test for the inserted newline; client smoke for prompt+GA+text and the glued form.
- A live-check note for why MUME sometimes sends no GA.

## Validation

New client smoke via `./run.sh --headless --script tests/<name>.gd`; MMapper test via its ctest; `tools/quick_gate.sh` with the touched smokes.

## Decisions and evidence

See the spec and ADR 0001; terms in CONTEXT.md.

## Live check: why MUME sometimes sends no GA

Not settled, so not guessed: to check in a live session (`Developer` capture, or MMapper's own log). Evidence so far:
the glued forms in `docs/combat-messages.md` ("Glued prefixes") come from log files, and that document already says
they may be the log writers' doing ("it is unclear which of them a live stream shows"). MMapper marks a prompt by the
go-ahead (`TelnetDataEnum::Prompt`), so a prompt that came without one reaches the client as the front of the next
line. What to look for live: a `MMapper.Terminal.Output` chunk or `MMapper.Log.Line` whose plain text starts with a
prompt (`LineStart.PROMPT`), with the time and what was happening (spam during a fight, a pager, a command typed ahead).
`LineStart.clean()` already takes such a prompt off before the Gags read the line.

**Run 2026-11-11, 20:36-20:40 (Europe/Berlin)**, with the user's yes: Idwar online through the MMapper sandbox and
`tools/live_play_driver.gd` (docs/manual/live-play.md), client at that day's origin/main, MMapper release build of
`mume3d`. Capture mode's all-log (`?` = a prompt ended by a go-ahead, `<` = a line) was searched for lines whose plain
text matches `LineStart.PROMPT`. Situations: login and the account menu, entering the game at the Crown of Arnor Inn
(Fornost), score/inventory/equipment/time/weather/look, an unknown command, `help`, `who`, six moves north/south
dropped into the driver's inbox at once, a minute idle (room noise from the north), rent.
Result: 37 prompts, 292 lines, every prompt ended by a go-ahead, **no line starting with a prompt**. So in quiet play
MUME always sends the go-ahead; the glued forms seen so far come only from log files.
Not covered: combat spam, MUME's pager, true type-ahead (the driver takes a command about every 1.3 s). Those stay the
suspects; `LineStart.clean()` already removes a glued prompt before the Line rules, so nothing waits on them. Whoever
sees a glued line live (the Developer capture's all-log) notes it here with time and situation.
Evidence on the test machine: `storage/play-test/fix215-live/all-2026-11-11-203555.log` (it holds the account menu:
keep it there, quote nothing from that part).

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: mume3d branch `claude/fix215-live-check` (this record only); the MMapper half is already in `mume3d`.
MMapper: https://github.com/lachupe/MMapper.git mume3d c616b8bf
Implemented: client on main (ConsolePanel.write(text, go_ahead), LineStart.clean(), tests/line_assembly_smoke.gd);
MMapper `PromptNewlines` + `TestProxy::promptNewlinesTest` in `mume3d`; live check done (above).
Validation: MMapper TestProxy 8 passed at the `MMapper:` commit; live run 2026-11-11 (above).
Next action: land this record.
Blockers / unverified: glued prompts in combat, pager or type-ahead not seen live (see Live check).

### Earlier hand-over (2026-10-15)

Updated: 2026-10-15 (Europe/Berlin)
Commit: mume3d branch `claude/gags` (this record's commit); MMapper branch `claude/prompt-newline-test` (since merged into `mume3d`)
Implemented: client -- `ConsolePanel.write(text, go_ahead)` ends Main's line at every go-ahead (not a twiddler) and
drops MMapper's inserted "\n" (or MUME's own) right after it, so no blank line; `LineStart.clean()`
(src/runtime/session/gags/line_start.gd) takes glued prompts off the front of a line before the Line rules (FEAT.34's Gags) read
it; the Transcript is written as it came. MMapper -- the inserted-newline decision moved unchanged into
`src/proxy/PromptNewlines.h`, `TestProxy::promptNewlinesTest`.
Validation: `./run.sh --headless --script tests/line_assembly_smoke.gd` ok, 19 checks; MMapper `TestProxy` 8 passed
(QT_QPA_PLATFORM=offscreen), `proxy.cpp.o` compiles, clang-format 18 clean. Gate: `tools/quick_gate.sh --base=origin/main` with line_assembly, gag_engine, gag_log, gag_editor, important_log, log_rule_editor, log_hookup and session smokes PASSED at 6b566ac4a (13 of 13, logs /tmp/mume3d-gate-977565).
Next action: land MMapper `claude/prompt-newline-test` onto `db/frontend-protocol-impl` and mume3d `claude/gags`.
Blockers / unverified: the live check above; a live session's Main after prompts (no window was opened). The stale
claim of `night-auto-lines` on console_panel.gd/important_log.gd/session_controller.gd (its branch is landed) was
overridden.
Proposed TODO / changelog text: FIX.215 -- every line starts clean: Main ends a line at each go-ahead whether or not
MMapper's inserted newline arrives (no blank line when it does), and a prompt glued to a line's front is taken off
before the Gags read it; MMapper's inserted-newline logic is now `PromptNewlines` with a unit test. Remaining: a live
check of when MUME sends no go-ahead.
