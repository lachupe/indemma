# 0121 — MUME parsing and multi-step command handling live in MMapper; the client stays a renderer
Status: accepted, revised in part by 0213 and 0302 (line rules)
Date: not recorded; command handling 2026-09-30   Decided by: the user
Tags: mmapper, protocol, architecture

## The user's words
> parsing and complex commands handling should be on mmappers shoulders.

## Decision
- A fact MUME does not publish as a GMCP package is parsed in MMapper and surfaced through its `GameObserver`, relayed to the
  client as an `MMapper.*` package. The client does not parse game text.
- MMapper also owns the conversations with MUME: sequences of commands that each wait for their reply (practise five times,
  sell several items), continuing or quitting the pager for a reply it asked for, and setting the MUME options the frontend
  relies on (`change viewer external` and similar). The client asks MMapper for an action and shows the outcome.
- The player can change such a setting back; MMapper notices when a setting it relies on is gone and falls back rather than
  break.

## Why
Not recorded beyond the quote.

## Alternatives considered
A separate proxy service between MUME and the client: weighed and deferred, not rejected; MMapper changes are proposed first.

## Consequences
Line Gags are matched in the client ([0001](archive/0001-gags-in-a-client-engine.md)), on top of the Log MMapper sends; MMapper
keeps the parsing. Paged replies: [0122](0122-every-mume-reply-may-be-paged.md).

## Sources
The session notes, 2026-09-30; docs/decisions/current-project-decisions.md "MUME boundary and durable state".
