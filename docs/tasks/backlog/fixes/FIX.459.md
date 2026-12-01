---
id: "FIX.459"
kind: "fix"
status: "open"
priority: "P3"
area: "fix/log"
renamed_from: []
owner: "unassigned"
---

# FIX.459 — Glued prompt seen live: note when MUME sends no go-ahead (combat, pager, type-ahead)

## Goal and scope

Follow-up of [FIX.215](FIX.215.md). Its live check (2026-11-11, quiet play) found a go-ahead after every prompt; the
glued forms in `docs/combat-messages.md` ("Glued prefixes") are known only from log files. Still unobserved live:
combat spam, MUME's pager, commands typed ahead faster than MUME answers. Nothing in the client waits on this:
`LineStart.clean()` (src/runtime/session/gags/line_start.gd) takes a glued prompt off before the Line rules read it.
This is an observation ticket, not a code change, unless a live case shows something `LineStart.clean()` misses.

## Acceptance

- During a live session that already includes one of those situations (no fight started for this ticket alone), the
  capture mode's all-log is searched for `<` lines whose plain text matches `LineStart.PROMPT`; the time, situation
  and the lines around it (no account-menu text) are noted here.
- If a glued line reaches the client in a form `LineStart.clean()` does not strip, that becomes its own fix.

## Validation

The search FIX.215 used: a regex of `LineStart.PROMPT` over `user://captures/live/all-*.log` (`?` marks a prompt ended
by a go-ahead).

## Decisions and evidence

FIX.215 "Live check" section: 37 prompts, 292 lines, none glued, in quiet play.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: piggyback on the next live session that fights or uses the pager
Blockers / unverified: live play needs the user's yes
