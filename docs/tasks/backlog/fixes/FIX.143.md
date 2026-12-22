---
id: "FIX.143"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.143"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1334-1337"
closed: "2026-11-02"
---

# FIX.143 Climb and swim toggle feedback is inconsistent

## Current triage

Fixed 2026-10-13 (claude/log-climb-fixes, off main 1e00b9c7). Cause: a mode letter's click sent MUME's
command and the cell waited, faded, for the next Char.Vitals, saying nothing; the only message the player
saw was MUME's own reply, which differs per toggle (a reply on `swim`, none on `climb`). Now every mode
letter answers its click on the line over the band once the next Char.Vitals confirms the state
(ModeLetters.answer -> ActionNotice.say(), in the plain text colour): "Climb on", "Swim off", "Sneak on",
"Sneak blocked" (the prompt's small s), "Ride on"/"Ride off"/"Ride ridden" (the small r). Nothing is said
for a click MUME refused (the model's own line answers that) or never answered within AWAIT_SECONDS, and
nothing flips optimistically: the answer waits for the serial, as the cell does.

Evidence: status_line_smoke 85 checks green, headless: each letter's answer words, and that a timeout says
nothing. Not verified live: the line's wording over a real session.

Evidence: ["TODO.md:1334 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1334–1337

- **FIX.143 Climb and swim toggle feedback is inconsistent** *user report, live play, 2026-10-11*.
  Toggling climb produces no message, while turning swim on does. Provide consistent visible confirmation of
  the resulting toggle state.

## Handoff / resume

Updated: 2026-10-15 (toggles, branches fix/toggles in mume3d and MMapper)
Reopened by the user (2026-10-15): "turning climb on still results in no messages in log. Turning it off writes a
message." The user typed `climb` (captures/live/all-2026-10-14-230826.log 23:19:55 and 23:19:56, `> climb`).
Cause (MMapper): `climb` answers "You will try to climb even under unsafe conditions.", the same sentence as the
`info` sheet's climb line. `CharLinesTracker::receiveLine()` (MMapper src/parser/CharLines.cpp, the sheet-opening
branch) opened a sheet on it and tagged the line `info`; the default rule `d.tag.info` (seeded at 0 by
tools/research/log_rules_seed.py, rightly for real sheets) drops it from the Log. The capture shows only
`MMapper.Char.Score {"climb":...,"reply":"info"}` for it and no `MMapper.Log.Line`, while "You won't climb anymore."
(no sheet match) went out as Log.Line priority 2. The 2026-10-13 fix (ModeLetters.answer -> ActionNotice.say()) only
speaks on the line over the band after a mode-letter click; it never writes the Log and says nothing for a typed
command, so it did not cover this.
The other toggles, from the captures, all reach the Log at 2: swim on "Ok, from now you'll try to swim.", swim off
"You won't try to swim anymore." (storage/shared-checkout-2026-10-13/files/captures/live/all-2026-10-11-220502.log
22:06:53-54), sneak on "Ok, you'll try to move silently for a while.", sneak off "You stop sneaking."
(all-2026-10-14-230826.log 23:19:48-50), ride "You pick up a mountain mule's reins and start riding him.", lead
"You stop riding a mountain mule." (rule d.s.mount_state, all-2026-10-11-220502.log 22:07:17, 22:10:48).
Fix (the mapper fix/toggles 0b3befe3): a swim or climb sentence that opens the sheet is still published as
MMapper.Char.Score but left untagged, so the Log ranks it 2 like the off reply; inside a real sheet (after its
language line) it stays `info`. No log-rule change: rules.json and the seed are unchanged. Spec note added
(docs/specs/mmapper_frontend_protocol_spec.md, the `info` sheet section).
Validation: MMapper TestCharLines notCharTest red before (kind INFO), green after (24 passed); TestLogRules 22 and
TestTradeLines 30 green; seed tests 9 OK.
Status then: needs-verification. Look live (MMapper rebuilt from the branch): type `climb` twice and click the C letter
twice; the Log tab should show "You will try to climb even under unsafe conditions." on and "You won't climb
anymore." off. `info` should still keep its sheet out of the Log.
Proposed changelog: FIX.143 turning climb on now writes MUME's reply in the Log, as turning it off does.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
