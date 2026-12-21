# 0122 — Any MUME reply may be cut by the pager; every multi-line reader handles it
Status: superseded by 0470
Date: 2026-09-30   Decided by: the user
Tags: mmapper, protocol

## The user's words
> Do not forget that any of mume output may be interrupted by pager.

## Context
The shop and guild dialog design for mume3d. MUME's pager stops a long reply with a line like
`*** Return: continue, b: back, r: redisplay, q: quit (73%) ***` and waits for input.

## Decision
- Every MMapper reader of a multi-line reply (shop lists, practice tables, trophies, help, `info`, boards, mail) recognises the
  pager line, keeps the reply open across it and knows whether it saw all of it.
- A client window on such a reply never treats a paged, unfinished reply as complete: it continues the pager (only while the
  client drives the session, and saying so) or shows what came and marks it incomplete.
- No design assumes a reply arrives in one piece; the player's own pager settings change where it cuts.

## Why
Not recorded beyond the quote.

## Consequences
Pager handling is MMapper's ([0121](0121-mume-parsing-and-commands-live-in-mmapper.md)).

## Sources
The session notes, 2026-09-30.
