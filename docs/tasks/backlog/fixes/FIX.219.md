---
id: "FIX.219"
kind: "fix"
status: "done"
priority: "P2"
area: "MMapper"
legacy_id: "FIX.219"
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-22: MMapper db/frontend-protocol-impl carries the join of wrapped lines (e5c546f6) with infoWrappedTest (TestCharLines.cpp:410) holding the user's two lines."
verified_before: "2026-12-02"
---

# FIX.219 — Info sheet loses sentences MUME wraps over two lines
## Goal and scope

The user (2026-10-16): "Somehow parsing of the info command missed a few lines", pasting the second halves of two
Info sheet sentences MUME had wrapped:

    Rivendell, and the Shire.
    You have scored 76,308,853 experience points and you have 459,609 travel
    points.

Cause (MMapper `src/parser/CharLines.cpp`): `CharLinesTracker::receiveLine()` matches each line on its own.
`g_welcome` (`^You are welcome in (.+)\.$`) needs the closing full stop on the same line, so the whole welcome list
is lost and its tail is a stranger line; `g_scored` needs "travel points" on one line, so xp and tp are lost. The
"You need ... to reach" line (`g_need`) breaks the same way once the numbers grow.

Fix in MMapper (parsing stays there): inside every reply `CharLinesTracker` reads (`info`, `score`, `stat`), a line
that does not end a sentence (no closing `.`, `!`, `?` or `)`) is joined with the next line by one space before
matching. Branch from fresh `origin/db/frontend-protocol-impl`.

Parent feature: FEAT.30 (the Info window).

## Acceptance

- The two pasted sentences, split as MUME split them, give welcome [..., "Rivendell", "the Shire"], xp 76308853 and
  tp 459609 in `MMapper.Char.Score` (reply "info").
- A split "You need ... to reach" line gives neededXp/neededTp.
- Unsplit sheets, `score`, `stat` and the effects list read as before; a sheet still closes where it closed.
- FIX.143's case holds: a lone `climb` reply does not open a sheet.

## Validation

- MMapper TestCharLines: new cases for the split welcome, scored and need lines (red before, green after); existing
  CharLines, LogRules and TradeLines tests green.
- Live by the user: `info` with a long welcome list and large xp.

## Decisions and evidence

- 2026-10-16 with the user: join wrapped lines (not per-pattern loosening), in MMapper, for all replies the tracker
  reads. Glossary: "Info sheet" (CONTEXT.md).

## Handoff / resume

Updated: 2026-10-16 (CEST)
Commit: MMapper db/info-sheet (from origin/db/frontend-protocol-impl); Indemma spec note on
claude/info-sheet
Implemented: CharLinesTracker holds a line of an open info/stat reply that does not end a sentence (no `.`, `!`,
`?`, `)`, or a lone final colon) and reads it joined to the next; a line beginning a sentence of its own (You, Your,
This, Perception:, OB:, Needed:, MMXP, MMAB, Wimpy set to:, "- ") is never a continuation; level, ability and
wimpy lines, lists and the languages table are never held; a reply ending on a held line reads it as it is.
Validation: TestCharLines 27/27 (new infoWrappedTest with the user's two lines, statWrappedTest), TestFrontend,
TestLogRules, TestTradeLines green; ctest 34/35, TestFont fails identically on the untouched development checkout
(fontconfig leak under ASan).
Next action: integrator lands db/info-sheet; the user checks `info` live (long welcome list, large xp)
Blockers / unverified: live; a sheet line wrapped over three lines is joined too but was never seen
Proposed TODO / changelog text: FIX.219 the Info sheet now reads sentences MUME wraps over two lines (welcome list,
experience and travel points); MMapper db/info-sheet. Unverified live.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: stage user verified by shots 2026-11-22: MMapper e5c546f6, TestCharLines infoWrappedTest.
