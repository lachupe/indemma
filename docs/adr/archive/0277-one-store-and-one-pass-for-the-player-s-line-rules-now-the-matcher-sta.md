# 0277 — One store and one pass for the player's line rules now; the matcher stays in the client until FEAT.456
Status: superseded by 0481
Date: 2026-12-06   Decided by: the user, on Fable's built-in client review (decision 4)
Tags: log, ui, input, architecture   Tickets: FEAT.456, FEAT.457, FEAT.541, FEAT.535   Amends: ADR 0213 (order of its steps)

## The user's words
> Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
> What can the user do, what can they redefine?
> Is it enough? How to fix?

Asked whether the plan should go ahead while the C++ line engine (FEAT.456) stays on hold, the user chose
"Yes, record it (Recommended)".

## Context
The review (<storage>/ui/client-review-fable.md): player line rules live in four places with three syntaxes (actions and
gags in the command engine, highlights.txt, the core's Log rules, the ActionModel's own read); highlights and gags reach the
Log only; rules see only stripped text lines. ADR 0213 put the one rule store behind the C++ line engine, which has been
on hold since 2026-12-04, so `#event` (FEAT.541) and the `#sound {PATTERN} {ID}` rule waited on it.

## Decision
1. Actions, gags, highlights and substitutes become records of one store in the player's layer files (the tt++ reader
   already returns all four kinds), matched in one pass per line that gives one answer (gag, style, substitute, rules
   fired), using the lib's compiled literal and regex matchers. This is ADR 0213 steps 2 and 3 with the matcher still in
   the client.
2. It deletes HighlightList, LineRuleList and the native gags with highlights.txt (converted once), and
   CommandEngine.hear()/gag_of() with ActionPattern. The core's Log rules stay until FEAT.456 steps 1 and 4.
3. When FEAT.456 comes off hold the pass moves into the C++ engine; nothing a player wrote changes.
4. FEAT.457 slice 3 (the tt++ form) comes first; `#event` (FEAT.541) no longer waits for FEAT.456; the `#sound` rule
   (FEAT.535 item 2) moves from FEAT.456 step 6 to this store's ticket.

5. A highlight colours its line in both the Log and the Transcript by default (the text untouched); a setting chooses
   Log, Transcript or both. The user first said "Log only", then (verbatim): "Nevermind, actually make ot both! Or
   configurable and both per d3fault!" Gags and substitutions stay Log-only (ADR 0213 item 2).

## Consequences
- One line gets one answer; no MUME words are matched outside the store, the lib and the ActionModel (a forbid check).
- FEAT.456 stays on hold; ADR 0213's destination is unchanged, only its order.
