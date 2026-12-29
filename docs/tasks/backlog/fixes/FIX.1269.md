---
id: "FIX.1269"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"live": "after the indemma-libs landing and native rebuild, prac away from a guild leaves no lone rule line in the Log"}
topic_plan: "self"
fast_check: "indemma-libs mumetext TestTradeLines"
deep_check: "indemma-libs ctest; live prac after the rebuild"
implementers: ["59cb7517-d512-4f8d-9794-05545f1cfb0b", "FIX.1269: dashed line in the transcript", "agy-ca702afd"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1269 — Unexpected white line in the log window
## Goal and scope

Request: player request 2026-12-18 "what is this white line in the log window?"; the user 2026-12-20: "The line in
transcript was something line `------------------------------` right between the lines. But I couldn't tell where it
comes from."
Outcome: the rule line of MUME's `prac` table (and of any trade table) is read as the table's own line, so it no longer
reaches the Log alone. Change in indemma-libs only; the Indemma client shows MMapper.Log.Line as it comes and needs none.
Depends on: none
Constraints: new parsing belongs in the shared libraries (AGENTS.md boundaries); the Log's rules are unchanged.

Fact and owner: none in docs/contracts/facts.json (the Log's ranking is indemma-libs' ImportantLog, the table reader
indemma-libs mumetext/src/mumetext/TradeLines.cpp).

## Acceptance

- `prac` away from a guild puts no line of its table in the Log, its rule (ASCII or U+2500) included.

## Validation

- indemma-libs `TestTradeLines charSkillsBoxRuleTest` (fails without the change), mumetext ctest 16/16.

## Decisions and evidence

- Found (2026-12-20): the test machine's live capture `captures/live/all-2026-12-18-223451.log` lines 4073-4099. At
  22:52:51 the player typed `prac` beside the ranger in White Timber House; MUME drew the rule under the heading as
  U+2500 `────` (in October's capture it was ASCII dashes). TradeLinesTracker's `g_rule` matched only `^-{5,}$`, so the
  rule got no GUILD tag, ranked as plain text (priority 2) and went out as MMapper.Log.Line, while the heading and rows
  stayed out of the Log. The Log thus showed the ranger's two says with a lone rule between them; the user looked 26 s
  later from Mill Road (117615), one step south.
- Decided (Claude, under the user's standing rule "remove a class of bug at its source"): one helper
  `line_text::isRule(text, minLength)` taking `-`, U+2500 and U+2501 replaces both rule patterns of the trade readers
  (the skills rule and the shop list's group separator). Not a game line to show: it is part of a table the Log already
  leaves out.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: indemma-libs fix/1269-prac-rule-line 841c82ab12f94624a14cf56c9e15dfaa1e6a4af2 (no Indemma commit)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: line_text::isRule in indemma-libs mumetext; TradeLines uses it for the skills rule and the list separator.
Validation: TestTradeLines 33/33 and mumetext ctest 16/16 at 841c82ab on the edit machine; the new test fails on
origin/main 9bb2206. mumecore/mumeproto not built here (the change is in mumetext only).
Next action: coordinator merges the indemma-libs branch into its main and rebuilds the native core.
Blockers / unverified: not checked in a live session after the rebuild.

## Player request
- Request `84acd5a16ca43c0d52222c41e66eb6a1` (2026-12-18T21:53:19.570Z, install `2d367134`), rooms: Mill Road (117615)
  > what is this white line in the log window?

## Request picture

- `<keep>/finds/request-pictures/84acd5a16ca43c0d52222c41e66eb6a1.webp` (Mill Road (117615))

## Question for the user

- F11 hides the HUD so the request screenshot doesn't show the log window, and a live Godot 4.7.2 audit of ConsolePanel found no spurious white border/scrollbar/separator. Could you share a HUD-visible screenshot or describe where the white line sits (horizontal above the command input, horizontal split-scrollback divider, vertical left scrollbar, or a text line inside the log)?

## The user, 2026-12-20: what the line was
- "The line in transcript was something line `------------------------------` right between the lines. But I couldn't tell where it comes from."
  So it is a row of dashes printed between two transcript lines, not a drawn border. First suspects: a separator our client
  inserts (reconnect/session marker, a reader or pager break, a block divider) or a game line MUME sends that the client shows
  without its context. Search the client for dash separators before asking for more.

## Note 2026-12-20

Waiting for the user (decided 2026-12-20: will test later). The fix (indemma-libs 841c82ab, a table rule in box-drawing characters counts as the table's line) is in the core of main 9f36876955, coordinator-confirmed. To close: the user types prac once in Indemma outside a guild; then the transcript excerpt and client SHA from that capture go to the coordinator. No stage could be set: the landing came through the core rebuild, not a Fixes: trailer.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
