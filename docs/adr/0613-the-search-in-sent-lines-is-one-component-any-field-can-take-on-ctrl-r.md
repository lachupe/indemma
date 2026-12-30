# 0613 — The search in sent lines is one component any field can take, on Ctrl+R
Status: accepted
Date: 2026-12-30   Decided by: the user (points 1 and 6); the interface session (points 2 to 5)
Tags: ui, input, hud   Tickets: FEAT.917

## Evidence
- The user, 2026-12-30: "Do the reverse search implementation in input. Try to frame it as abstract component. May be we use it in other places."

- The user, 2026-12-30, asked whether Up should open it whenever something is typed, with Ctrl+R kept: "Up was the default search key, use it too".

## Decision
1. The command line has a reverse search, made as a component and not as a part of the console.
2. The matching (`LineSearch`) knows only lines of text; the popup (`ReverseSearch`) knows only a text field and a call that gives its lines.
   Neither knows the console. A second place attaches the component; it does not write another search.
3. The component owns no key (0483, point 4). `#edit search` works on the field that has the caret; the shipped key is `text:Ctrl+R`.
   Moving, taking and leaving use the field's own keys: Up and Down, Enter, Tab, Right or End, Escape.
4. What is typed is the search itself, in the field. Enter sends the chosen line; Tab, Right, End or a click puts it on the line to be
   changed; Escape or leaving the field gives back what was typed before.
5. Never in a field that hides what is typed. The command line keeps 500 sent lines in each tab, up from 100.

6. In the command line Up opens it too, when something is typed and a sent line other than that very text fits; the newest such line is
   chosen. On an empty line, or where nothing else fits, Up walks through the lines sent as before. Down past the newest match leaves the
   search.

## Why
Ctrl+R is the key a shell uses for it, so it need not be learnt. Not recorded beyond the request for the rest.

## Consequences
- A bound key or button can start it: `#edit search`.
- A field without the component ignores the command.

## Sources
FEAT.917; `docs/current/hud-and-input.md` (Reverse search); `tests/reverse_search_smoke.gd`.
