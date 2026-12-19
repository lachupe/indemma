---
id: "FIX.1269"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Log window renders without spurious white line artifact"}
topic_plan: "self"
fast_check: "Focused GDScript log window layout/style smoke test"
deep_check: "quick_gate.sh + visual check"
implementers: ["agy-ca702afd"]
blocked_on: "user"
---

# FIX.1269 — Unexpected white line in the log window
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Log window renders cleanly without any unexpected/spurious white line artifact.

## Validation

- `tests/game_log_smoke.gd` (or focused log window layout smoke test)
- `tools/quick_gate.sh --landing`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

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
