---
id: "FEAT.467"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.467 — News, boards, justice, mail, books and help: one long-text reader with a picker
## Goal and scope

The user, 2026-12-03 (exact words):
> Another feature request - news, board reader

A reader for MUME's news and its boards inside the client: a window that lists posts (MUME's news, the boards in reach:
the board commands' lists), opens one, and keeps what was read. To design: what MUME exposes (news command, board
`read`/`list`, any GMCP for them), how the client fetches without spamming (once on login, on request), and where the
window lives (Game menu or the top bar). Study first (indemma-research), then the user picks the shape.

Fact and owner: new.

## Acceptance

- The player can read MUME's news and a board's posts in a window, without typing the commands.

## Validation

A reader smoke with synthetic MMapper.View.Text and MMapper.Board.List; MMapper TestFrontend for the list reader;
quick_gate; an off-screen picture of the window (1280x1040 like the user's); the user's look online.

## Decisions and evidence

- The user's picture: <storage>/ui-1203/characters-window.png (2026-12-03).

## Study 2026-12-03 (MUME docs audit) and the extended scope

The user, 2026-12-03 (exact words, the bullet this extends):
> * news reader, board reader, help files reader -> all about the same, long texts with pager. Plus some interface to select what to read, examine the board or news files. There are a few boards, news and justice at least.

and later the same day: "Also magic locate and watch room, scouting , map command and weather command i think. All
give huge output. Probably transcript is out best friend at the moment".

Scope now: **one long-text reader** for news, justice, boards, mail, books, help files and MUME's other paged
output, with a picker of what to read. The Transcript stays the main surface: everything still reads there.

What MUME offers (help pages fetched 2026-12-03; details in `<storage>/mume-docs-audit/COMMANDS.md`, "Boards, news,
mail, books, help"):
- **news** (anywhere): `news` (unseen list, like `look board`), `news all|whole`, `news next`, `news <n>`,
  `news tail [n]`, `news search <text>`, `news reset`, `news catchup [n|-n]`. Archived after a real year.
- **justice** (anywhere): the justice board (punishments of cheaters), same syntax as news (help justice).
- **boards** (standing at one; "There are many boards about Arda", help boards): `look board` (unseen, not
  archived), `look whole board [by <name>]` (seen `+`, archived `-`, marked `*`, kept `#`), `look threads`,
  `look all threads`, `look thread <n>`, `search board <text>`, `read <n>|next|last|forward|origin`,
  `read thread <n> [next|whole]`, `tail [n|words|by <author>]`, `catchup [n|name|thread n]`, `reset`,
  `mark/unmark <n|last>`, `write`, `reply [quoted] [n] [by mail] [title]`, `edit`, `remove <n>`.
  A listing row looks like "1969 : How to hunt food (Huntar)" (help faq5).
- **mail** (at a mailbox): `look mail`, `look sent mail`, `read <n>`, `tail [n] [by] [to]`, `write <title> @<name>`.
- **books** (in a library): `look books`, `read <book>`, `read <book> contents|chapter <n>|all`.
- **help**: `help <topic>` (through the pager), `help -v <topic>` (to the viewer), `help subjects`, `rules <topic>`.
- **viewer vs pager**: `view` instead of `read` sends boards, mails, books and maps to the viewer: with
  `change viewer external` that is GMCP MUME.Client.View, which MMapper already hands to Indemma as
  `MMapper.View.Text` (spec 34.5). Indemma shows none of it today: FIX.847. The pager (`*** Return: continue, b:
  back, r: redisplay, q: quit (73%) ***`, spec 34.1) is used for help and long lists.
- `view conquerors|explorers|wizlist|wizretired|war|warlords|warshared` go to the pager.
- The long ASCII outputs the user named: `map [rooms|weather|fog|travelled|darkness] [global]` and
  `weather local|global|fog` (ASCII maps of Arda with letter keys, help map and help weather), and the locate disc
  (63 lines x 64 columns through the pager; FEAT.487).

Design (proposal for the user's pick):
1. **Reading goes through the viewer.** The reader sends `view <n>` / `news <n>` / `help -v <topic>`; MUME's text
   comes whole as MMapper.View.Text (no pager to answer). Whether `news <n>` and `justice <n>` honour the viewer is
   to verify live; if not, the reply is collected as a quiet command (spec 36; MMapper's table would need `news`,
   `justice`, `look board`, `look mail`, `look books`, `tail`, `help` added, each read-only, except `news next` and
   `read next`, which mark as read and so stay typed).
2. **Lists are parsed by MMapper** into `MMapper.Board.List {board, kind: news|justice|board|mail|books|help,
   rows:[{n, title, author, seen, archived, marked, kept, thread}]}` (MUME parsing belongs to MMapper).
3. **The window**: left a picker (News, Justice, and "the board here"/"Mailbox"/"Library" when the room has one —
   the fixture card's board already knows it, src/runtime/hud/fixture_verbs.gd —, Help with a topic search), middle
   the list (unseen bold, filters: unseen / all / by author / thread), right the text in a pager-free scroll with
   Next unseen, Previous, Reply (FEAT.488), Mark, Catch up to here. Monospaced for ASCII pages (map, weather,
   locate discs, `help` tables).
4. **Opening it**: the game menu ("News & boards"), a click on a board in the room (replace the fixture card's
   `read board`, which MUME refuses without a number, with "Open the board"), and the login's "There is news" line.
5. **Help**: `help subjects` list as the help picker's index; "See also" names as links.

MMapper must change: **yes** for the lists (`MMapper.Board.List`) and the quiet-table rows; no for viewed texts
(MMapper.View.Text exists).

Files an implementer touches: src/runtime/session/trade_state.gd (the View stub moves to a reader state),
a new reader window under src/runtime/hud/, src/runtime/hud/fixture_verbs.gd / data/items/fixtures.json (board
verb), src/runtime/session/quiet_read.gd, src/runtime/session/protocol.gd; MMapper src/parser/ (board list reader),
src/parser/QuietCapture.cpp, src/frontend/, the spec.

Acceptance added: the reader lists News, Justice and the board in reach; opens a post whole without the pager;
"Next unseen" walks the unread; help topics open by name; every text also stays in the Transcript.

## Answer 2026-12-03 (Fable's question)

Fable asked whether a text the reader opens should still be written whole into the Transcript. The user (exact words):
"we need additional transcript setting
Show boards,
Show stat
Show descriptions
Things we can possibly remove, because we show them well somewhere else.

Per default: boards off, stats on, description off". The settings are FEAT.491; the reader takes boards when the setting is off.

## Handoff / resume

Updated: 2026-12-03 CET (study added)
Commit: none
Implemented: none
Validation: none
Next action: FIX.847 first (viewed texts shown at all); a live check of `news <n>` with the viewer external; then the
spec section for MMapper.Board.List and the user's pick of the window's shape
Blockers / unverified: none

## The user, 2026-12-11: boards need the room

> For the boards you have to be in the room with them

The board entry in the picker exists only while the player stands in a room with a board (the room contents name it);
News, Justice, mail and help are available anywhere.

## Carried over from FEAT.589 (2026-12-21)

The user, 2026-12-09: "Reader of the news posts?" Asks to keep: marks what is new since the last look (kept per profile); a notice says when a new post has appeared. Tell the user where the News reader is when this closes.

## Refresh 2026-12-22

Built, against "Implemented: none": 3baac6a2b7 (2026-12-13) and 09cdf2d2c9 (2026-12-19). src/runtime/hud/global_reader_window.gd holds News, Justice, FAQ, Help and Viewed; room_reader_window.gd the boards of a room. Left: mail and books checked, and the notice for a new post carried over from FEAT.589 (news reader).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
