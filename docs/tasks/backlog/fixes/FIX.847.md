---
id: "FIX.847"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "ui/reader"
renamed_from: []
owner: "unassigned"
landed: "c030849298bc 2026-12-03"
stage: "shots"
branch: "fix/viewed-texts-847"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.847 on a main checkout with a Godot slot"
prove_by: "viewed_texts_smoke"
---

# FIX.847 — Viewed texts vanish: MMapper.View.Text (view, help -v, books, mail) reaches the client and nothing shows it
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

Found while studying the third bullet ("news reader, board reader, help files reader -> all about the same, long
texts with pager").

The bug: MMapper claims MUME's viewer for the driving frontend (spec section 34.5, "The viewer"): it sends
`change viewer external` once per login and hands every viewed text (GMCP MUME.Client.View) to Indemma as
`MMapper.View.Text {title, text}` instead of opening its own window. Indemma subscribes (`MMapper.View 1`,
src/runtime/session/mume_link.gd) and keeps the last one in TradeState (src/runtime/session/trade_state.gd,
"a stub: the last one is kept"), emitting `view_text`, which nothing connects to. So `view 12` at a board,
`help -v rescue`, a book or a mail sent to the viewer, and `view` of a map show nothing anywhere: not in a window, not
in the Transcript.

MUME's help (https://mume.org/help/view and /help/change_viewer, fetched 2026-12-03): "The view command can be used
instead of read to send the output of boards, mails, books, and maps to your current viewer." "change viewer
off|simple|external".

Fix: until the reader of FEAT.467 exists, write every viewed text into the Transcript (Main) whole, with its
title as a header line, so nothing is lost (the user, 2026-12-03: "Probably transcript is out best friend at the
moment"); FEAT.467's reader then opens it as well.

Fact and owner: viewed texts, owner TradeState today; the stub becomes a real consumer (one owner, the reader once
it exists).

MMapper must change: no.

Files: src/runtime/session/trade_state.gd (or move the View package to its own small reader), the console panel's
write path (src/runtime/features/console_panel.gd), a smoke with a synthetic MMapper.View.Text.

## Acceptance

- A `MMapper.View.Text` appears in the Transcript (Main) whole, under its title, in the order it came.
- Nothing is dropped when several come in a row.

## Validation

A headless smoke feeding MMapper.View.Text; quick_gate; live: `help -v rescue` and `view <n>` at a board.

## Decisions and evidence

- Source of the claim: MMapper src/mainwindow/mainwindow.cpp ("While the driving frontend has claimed the viewer, a
  viewed text ... goes to it as MMapper.View.Text instead, and MMapper opens no window of its own").

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: branch fix/viewed-texts-847: ViewedTexts (src/runtime/session/viewed_texts.gd, SessionReaders.viewed) is the one
reader of MMapper.View.Text, signal `viewed(title, text)`; SessionController writes each into Main through
ConsolePanel.write_viewed() (header "── title ──", every line in MUME's colours, plus a "· viewed: …" line in the Log);
TradeState's stub deleted; decoder shape {title, text} added; facts row view.text.
Validation: tests/viewed_texts_smoke.gd (synthetic frames through the decoder: order, once, whole, size cap); quick_gate.
Next action: land; then the live check (`help -v rescue`, `view <n>` at a board); FEAT.467's reader connects to ViewedTexts.viewed.
Blockers / unverified: live MUME (what it answers to `change viewer external`, spec 34.5); the look of the header line.
