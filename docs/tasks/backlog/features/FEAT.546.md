---
id: "FEAT.546"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.456"
closed: "2026-12-09"
---

# FEAT.546 — One store and one pass for the player's line rules
## Goal and scope

The user (2026-12-06): "Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
What can the user do, what can they redefine?
Is it enough? How to fix?"

From Fable's built-in client review, <storage>/ui/client-review-fable.md, section 5.4 row 4. Section 4 row 2 (player rules on the main text) and section 5.4 step 4. One rule record and one store for the player's line rules now, the matcher behind one interface: actions, gags, highlights and substitutes become records in the layer files (`TtLanguage.read` already returns all four kinds), matched in one pass per line by `LineRules.answer(line)`, which gives one answer (gag, style, substitute, fired rules). The pass uses the lib's compiled literal and regex. The Gag and Highlight editors edit the record. `#sound {PATTERN} {ID}` comes free here: FEAT.535 item 2 moves from FEAT.456 step 6 to this ticket.

Deletes: HighlightList, LineRuleList, the HighlightRule/GagRule syntax, native/gags, highlights.txt (converted once), `CommandEngine.hear()`/`gag_of()` with ActionPattern. It removes two systems; the core's Log rules stay the other one until FEAT.456 steps 1 and 4. When FEAT.456 is taken off hold the pass moves into the C++ engine and nothing a player wrote changes.

Fable's decisions that bind it (review 5.2): 4. ADR 0277 records the user's decision: one rule store now, FEAT.456 stays on hold, a highlight colours its line in both the Log and the Transcript by default, a setting chooses Log, Transcript or both (the user: "Nevermind, actually make ot both! Or configurable and both per d3fault!"). It amends ADR 0213's order.

Place in Fable's order (review 5.4): after FEAT.457 slice 3 (step 1); order 1, then 2 and 7, then 3, then 4, then 5 and 6; 8 and 9 any time after 1. The Coordinator routes the client-language plan, steps 1-8, to Spells and skills as one track.

Fact and owner: the player's line rules (client language layer files, ADR 0159; FEAT.457 owns the parser); the one pass `LineRules.answer` becomes the owner of 'a line's fate' in place of the four deciders (review 3.5); the building branch adds the facts.json row. Find others with tools/facts.py who.

## Acceptance

- One line gets one answer.
- No MUME words are matched outside LineRules, the lib and the ActionModel (forbid-across-tree check, ratchet).
- Highlights stay in the Log only (ADR 0277); gag and substitute stay Log-only (ADR 0213 item 2).
- A player's old highlights.txt converts once and says so.

## Validation

Rule tests on one line with action, gag, highlight and substitute; the forbid-across-tree ratchet; quick_gate.

## Decisions and evidence

- Fable, 2026-12-06 (the user away): <storage>/ui/client-review-fable.md, sections 4, 5.1, 5.2, 5.4.
- ADR 0277 (the user's decision on this step: one rule store now, FEAT.456 on hold, highlights stay Log-only); ADR 0213 (the order it amends), ADR 0214 (tt++ form).
- The plan was written without a live test; nothing here was run.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: Write the LineRules record and answer(line) interface against the lib's compiled pattern once steps 2 and 3 are in.
Blockers / unverified: FEAT.457 slice 3, then FEAT.545 (step 2); step 3 (FEAT.541) comes first in Fable's order.

### 2026-12-09 (ADR 0302: powwow form stays)

Superseded by FEAT.456 (ADR 0302 item 5): the one store and one pass are built in the library at once, not first in the client. The editors' part (the Gag and Highlight editors write `#gag` and `#mark` lines) goes with FEAT.456.
