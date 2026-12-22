---
id: "FIX.352"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.352 — Shop window keeper field: the placeholder says "list <words>" but the field adds list itself, and Enter on an empty field empties the table without asking
## Goal and scope

Live test 2026-11-02 at The Grocery: the shop window's keeper field reads "Ask the keeper: list <words>, Enter". Typing
"list apple" sent "list list apple" and MUME answered "There are no such things for sale." with an empty table; typing "list" alone
did the same; typing just "apple" worked (large yellow apple, apple). Enter on an empty field emptied the table and sent nothing;
the "All" chip brought the full list back (pictures storage/play-test/out/shots/30-list-apple.png, 33, 35-apple.png, 36-all.png).

## Acceptance

- The placeholder says what to type ("an item word: apple") or the field strips a typed leading "list ".
- Enter on an empty field asks for the full list (or does nothing and keeps the table); it never empties the table.
- A failed list ("There are no such things for sale.") is shown in the window's status line, not only as an empty table.

## Validation

A rule test over the field's text-to-command rule (leading "list", empty, a word) and a live check at a grocer.

## Handoff / resume

Updated: 2026-11-02 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: Verified live 2026-11-02 (Idwar, fix/play-test-bugs-1102 at ea66d474c and later): typing 'list apple' lists apples; the field's placeholder reads 'Ask the keeper: an item word, Enter'. Closed on the user's word. The fix is on that branch, landed by the integrator. (tools/live_play_driver.gd, the user's character Idwar, The Grocery #3924 and the Crown of Arnor Inn #3926)
Next action: a worker reproduces and decides the wording or behaviour
Blockers / unverified: whether the prefix is deliberate (a typed command line) or only the wording
