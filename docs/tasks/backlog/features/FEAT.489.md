---
id: "FEAT.489"
kind: "feature"
status: "open"
priority: "P3"
area: "ui"
renamed_from: []
owner: "unassigned"
---

# FEAT.489 — Small MUME views: who and where list, MUME's change settings page, achievements and quests
## Goal and scope

The user, 2026-12-03 (exact words, the whole request):
> Launch an agent to dig up, check and implement:
> * gmcp group support, grouping support in general (X raises hand -> group him via showing gup button or quick action)
> * someone says and tells "resc" or 'rescue" -> button, or quick action to try "rescue X"
> * news reader, board reader, help files reader -> all about the same, long texts with pager. Plus some interface to select what to read, examine the board or news files. There are a few boards, news and justice at least.
> * May be a filtered reader for communications, with short timestampt.
> * timestampt on keypress in transcript and log
>
> Read the whole mume docs, see if i am missing something!
> Check all commands and what the user can do!

The study behind this ticket: `<storage>/mume-docs-audit/` (COMMANDS.md, GMCP.md, GAPS.md), from MUME's help pages
fetched 2026-12-03 (https://mume.org/help/<topic>, pages generated 2026-11-30) and the community logs in
`keep/mume-logs/elvenrunes`.

Small gaps found by the study ("Check all commands and what the user can do!"), one ticket for the area; each part
can land alone.

1. **Who and where.** `who [<group>] [alphabetically|number]` (groups: rangers, newbies, novices, champions,
   heroes, legends, a race, a class, ...), `whois <name>`, `where` (players of your zone or group; help where) are
   text only. A small "Who" window: the list (a quiet read; `who` is in MMapper's quiet table, spec 36.7), a group
   picker, per-name Tell and Whois buttons; `where` beside it (MMapper must add `where` to the quiet table: read-only
   by MUME's help, listed there as "left out until someone needs them").
2. **MUME's own settings (`change ...`).** No page for: brief, spam, compact, autoexits, autoride, incognito,
   language, mood, wimpy, alertness, spellcasting (effort), hints, beep, width, height, title, description, whois,
   url. A "MUME settings" tab in Settings listing them with their values where MUME or GMCP says them (Char.Vitals
   alertness, mood, spell-effort; MMapper.Char.Wimpy), each change sending `change <x> <value>` on click. Never
   change xml, viewer, editor, encoding, charset, prompt (MMapper's).
3. **Achievements and quests.** GMCP Event.Achieved {what} is a stub (src/runtime/session/mume_link.gd); show a
   short toast ("Achieved: ...") and keep a list; `achievements` and `quests` (help achievements, help quests) as a
   reader page (FEAT.467's reader).
4. **Beep.** A player's `beep` makes a short sound (Comms; FEAT.484 has the channel).

MMapper must change: only for part 1's `where` (one row in `g_quietWords`, src/parser/QuietCapture.cpp) and a
reader for `who`'s list if the client wants it structured (else the client shows the reply's lines).

Files: src/runtime/hud/ (a who window; settings_window.gd tab), src/runtime/session/mume_link.gd (Event.Achieved),
src/runtime/session/quiet_read.gd, smokes.

## Acceptance

- Part by part as above; nothing is sent without a click.

## Validation

Smokes per part; quick_gate; the user's look.

## Decisions and evidence

- <storage>/mume-docs-audit/GAPS.md items 11-14 and 17.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: part 2 (settings page) first, it is the most used
Blockers / unverified: what MUME prints for bare `change` (the list of values) today

## Split 2026-12-26

Quick Who dialog (HUD button, click player to tell or whois) and whois UI display split into FEAT.801 per user request (2026-12-26).
