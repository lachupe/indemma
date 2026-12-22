# 0526 — The rules for bake steps and bake code stand on one page, each with its check
Status: accepted
Date: 2026-12-22   Decided by: the user (the page), the Bake session (the rules that are new)
Tags: bake, architecture, process   Tickets: FEAT.724, FEAT.586

## Evidence
> Add one more critical point to your work - Make sure to state exact rules in the documents for bake code, steps etc. (the user, 2026-12-22)

> Take over, decide what you do. I know some steps are not doable without godot due to shader use, but i think this is mostly one or two.
> (the user, 2026-12-22, on the rebuild of the bake)

> So, i moved it in the layour editor? WHy isn't this move applied where all other moves are?? This should have been the case right after! This is the
> idea! (the user, 2026-12-22)

## Context
The rules of the bake stood in about twenty decisions, in the names of tests, and between the lines of two pages that describe the bake and are partly
out of date. AGENTS.md had four lines about it, the workers' card one. From 2026-12-01 to 2026-12-21 there were 1,604 commits to the bake without
merges, about 400 of them repairs. The test that was to forbid tools in bake code read 14 of 656 files.

## Decision
1. `docs/contracts/bake-rules.md` owns the rules for bake steps and bake code. Every rule has a number, says what holds it, whole or in part (the
   runner, a test, or a reviewer), and names the decision it comes from. The other bake pages describe; they set no rule.
2. Most rules are collected from decisions in force and keep their meaning. New with this record are:
   - each job once: no second pass, no second layout, no copy under another name (1.4);
   - no result without a reader (1.5);
   - Godot makes a result only in `8f`, where the game's own land shader draws it, and in `8g`, where the game's own `GroundRaster` is to have no
     twin in Python (ADR 0350); `8t` is to become Python with FEAT.586; one more step with Godot needs the user's word (1.6);
   - a step that can run longer than five minutes saves finished units on the way (1.7). ADR 0458, 11 allowed that; a shorter step may stay one
     transaction (ADR 0472, 3);
   - no step reads more files of other steps than today (2.6);
   - one unit is one piece, and no piece holds a document about the whole map (3.3);
   - the parent of a pool only hands out and collects, and no step starts processes of its own (3.5). The plane tiles of the land are the one
     exception, by ADR 0467, 10 and 11;
   - every step that calculates by unit has a test that an edit on a kept store gives what a cold run gives, byte for byte (3.7); solved heights keep
     the margin of ADR 0466, 4;
   - the log gives every part longer than five seconds its own line and true name (3.6);
   - a tool that says what a change wakes asks the code keys and has no list of its own (4.4, FIX.1419);
   - two steps may share the one file that packs and reads a kind of piece, declared with its reason, as ADR 0459, 3 allows it for a rule (5.2);
   - a loop goes to C++ only when it is measured as the slow part and no better method helps (5.8);
   - no pass repairs an earlier pass (5.10);
   - a hand edit that cannot be applied is reported with its room and the reason (6.2);
   - a hand edit counts in every step, every check and the game right after it is made (6.1, the user's word; ADR 0529 names the one file), and a small
     edit has no way of its own (6.3);
   - a check stands right behind the last step that writes what it reads (7.2), and leaves out no whole kind of room, space or side (7.4).
3. Where the code still breaks a rule, part 10 of the page names the breach and the ticket that ends it. The branch that repairs it deletes the line.
4. What one step may read and must write is printed from the recipe (`python3 -m bake.tools.step_contract TAG`), never copied by hand.
5. A rule changes by a decision record. Its wording may be made clearer without one.

## Why
An agent reads what is short, exact and named in its first instructions. A rule that names its test can be checked, and a rule that admits it has none
tells the reviewer where to look. A copied table of steps was out of date within a day.

## Consequences
- AGENTS.md, the workers' card, the reviewer's card and `bake/AGENTS.md` point to the page.
- `tests/test_bake_rules_page.py` holds the page to the recipe: every step has its line, every named test exists, Godot starts only where the page says,
  and the files between steps only become fewer.
- A branch that adds or removes a step changes part 9 of the page.

## Sources
ADRs 0019, 0055, 0212, 0350, 0458 to 0467, 0472, 0515, 0518, 0523, 0525, 0529; `<storage>/bake-review-1221/STUDY.md`; FEAT.586.
