---
id: "FEAT.488"
kind: "feature"
status: "open"
priority: "P2"
area: "ui/reader"
renamed_from: []
owner: "unassigned"
---

# FEAT.488 — Writing to MUME: board posts, mail, bug, idea, typo and report in a client editor (MUME.Client.Edit)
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

Found by the study ("Read the whole mume docs, see if i am missing something!"): reading boards and news (FEAT.467)
leads straight to writing: `write <title>` and `reply` at a board, `write <title> @<name>` at a mailbox, and `bug`,
`idea`, `typo`, `report` to the Ainur, all open MUME's editor (help write, help report, https://mume.org/help/,
fetched 2026-12-03).

How MUME edits (help change_editor, help gmcp mume.client): `change editor line` is MUME's line editor (type lines,
`%e` to end, `%q` to cancel, `%h` help); `change editor mume` uses the remote editing protocol: GMCP
`MUME.Client.Edit {id, title, text, max-size, allowed-ranges}`, answered by `MUME.Client.Write {id, text}` or
`MUME.Client.CancelEdit {id}`, MUME confirming with its own Write/CancelEdit {id, result} or MUME.Client.Error.

In Indemma now: no editor. MMapper takes every MUME.Client.Edit into its own Qt editor window
(src/mpi/remoteedit.cpp) and publishes nothing to the frontend; with MMapper's window hidden (the usual Indemma
setup) the player cannot write a post or mail except by MUME's line editor typed line by line.

Proposal: as with the viewer (spec 34.5), the driving frontend claims the editor: MMapper publishes
`MMapper.Edit.Open {id, title, text, maxSize, allowed}` and takes `MMapper.Edit.Write {id, text}` /
`MMapper.Edit.Cancel {id}`, relaying MUME's result as `MMapper.Edit.Result {id, ok, error}`. The client opens a
plain text window (title, a text box sized to `max-size`, Send and Cancel, a byte counter, characters outside
`allowed-ranges` refused as typed); Escape asks before throwing a draft away; drafts survive a disconnect.

Fact and owner: the open edit session, owner a new EditState (client) and MMapper's RemoteEdit.

MMapper must change: **yes** (frontend claim of the editor, four packages, spec section, tests).

Files: MMapper src/mpi/remoteedit.cpp, src/frontend/ (packages), mainwindow.cpp (claim like the viewer), tests;
Indemma src/runtime/session/protocol.gd, mume_link.gd (subscribe), a new edit window under src/runtime/hud/,
smokes.

## Acceptance

- `write Hello` at a board (with `change editor mume`) opens the client's editor with MUME's title; Send posts it;
  MUME's result is shown; Cancel cancels it at MUME.
- The same for mail, reply, bug, idea, typo and report.

## Validation

MMapper TestFrontend with a synthetic MUME.Client.Edit; Indemma smoke; quick_gate; live: a post on a board the user
picks (writes to MUME: ask the user first).

## Decisions and evidence

- <storage>/mume-docs-audit/GMCP.md, "MUME.Client".

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: the spec section (editor claim), then MMapper, then the client window
Blockers / unverified: whether MMapper sets `change editor mume` itself today (spec 34.5 does it only for the viewer)
