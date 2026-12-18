# 0212 — A fact the player sees has one writer; the registry names it
Status: accepted
Date: 2026-12-02   Decided by: the user via the coordinator
Tags: architecture, bake, tests, process   Tickets: FIX.800, FIX.792-798

## The user's words
> I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.

> Do that, plus we need to align on architecture, i guess. The way things are built and where and what is decided. Secured by instructions, ADRs and reviews.

## Context
On 2026-12-02 the root-cause run (FIX.792-798) found that each kind of visible fault (ways, walls, doors, models,
heights) is decided or drawn by several code paths, and that a fix reached one of them. The one-writer audit
(the one-writer audit of 2026-12-02 (FIX.800)) found the same shape beyond those tickets:
- 15 Python copies of game rules, linked only by a comment. Where a parity test exists the two sides moved together.
  Where none exists, one side changed alone 68, 116 and 177 times.
- A storey's 4.6 is copied in 12 files.
- "Is this room roofed" is asked of the terrain name in 12 places, with different lists.
- Old-world fallbacks keep the old rule alive.
- The eight new tickets planned two writers of one file.
AGENTS.md rule 1 ("never leave two systems side by side") has stood since 2026-10-30. Every copy was made after it,
as a new feature or bake stage, never as a fix.

## Decision
1. **One writer per fact.** Every fact the player sees (where a thing stands, how high, what it looks like, whether it
   is there) has one owner, a stage and a file:function. The owner is listed in `docs/contracts/facts.json`, the registry.
   Every other place reads the owner's record, calls the owner, or imports the owner's number.
2. **The stages are fixed** ([where things are decided](../architecture/where-things-are-decided.md)): the map, the hand, the found layer, the
   bake in Python, the bake's Godot steps, the world files, the game. A stage decides only its own facts and never works
   out again what a lower stage decided. The game decides only the state of play and how a record is drawn.
3. **The bake decides and ships a record; the game reads it.** A game rule the bake needs runs in a Godot bake step
   (`bake/steps/`), which writes the record. Python does not copy it. ADR 0041 (sides) and 0042 (door looks) are cases of
   this rule.
4. **A mirror is declared or it is not allowed.** Where both sides must decide the same thing (a hand row's validity,
   room keys, word lists), the copy is a registry row with a parity test. The test runs both sides on the same rows
   (`tests/fixtures/parity/<fact>.json`). A comment saying "as the game does" is not a link.
5. **Numbers have one home per language.** These are `src/shared/core/grid.gd` and its peers in GDScript, and `bake/grid.py` in
   Python, tied together by a test. No module keeps its own 4.6 or 16.
6. **No fallback outlives its record.** When a record takes over a rule, the reader's old path is deleted in the same
   landing. An older world is refused with a message, not drawn by the old rule. This continues ADR 0034 and 0172
   ("no silent fallback").
7. **A check reads what is drawn.** A test or census reads records and drawn meshes and imports the owner's numbers.
   It never works the rule out again with its own numbers.
8. **A new fact gets its owner in the same branch.** That holds for a new layer, a bake stage or a feature, not only a fix.
   The branch adds the registry row, and its hand-over carries an "Owner:" block naming the following:
   - the fact;
   - its owner;
   - every other place that computes or draws it;
   - what happened to each of those (deleted, or made to call the owner).
   A branch that patches one writer and leaves another standing does not land.

## Why
A fix reached one writer and the other stayed, so the same fault came back in another room weeks later, to another
worker. Only a list of facts and owners, checked by a test, makes "is there already a writer of this?" a question with
an answer. A comment in the other file is not such a list.

## Consequences
- These checks enforce it:
  - `tests/test_fact_owners.py` runs in every quick gate (one writer per record, forbidden copies only shrink, every
    mirror has its parity test, new undeclared mirrors are red). A forbid gives the removed form as `sample`, which its
    pattern must match; a forbid that matches nothing in the tree and has no sample counts against `unmatched_ceiling`
    in facts.json, which only falls (FIX.957, 2026-12-17);
  - `tools/handover_check.sh` refuses one side of a mirror changed alone, and a known copy patched instead of deleted;
  - an override trailer (`Mirror-checked:` / `Duplicate-touched:`) shows in the landing log.
- Reviews: the coordinator reads the Owner block of every branch that touches a registry row. A branch that adds a new
  fact, a new bake stage or a new mirror gets one architecture review against this record before it lands. The user
  asked for these reviews, so they are not the "review passes" AGENTS.md otherwise rules out.
- AGENTS.md rule 1 gains one sentence: a new stage or layer is a writer too. Look the fact up in facts.json first.
- The ticket templates gain the line `Fact and owner:`.
- Day one, every copy known today is in the registry as `known`, with the ticket that removes it. `tools/facts.py left`
  counts what remains, and the goal is 0.
- Refines AGENTS.md principle 1 and ADR 0041 / 0042 (cases of decision 3), and continues ADR 0034 / 0172 (decision 6).
  It supersedes none.
- Cost: a rule the bake needs from the game now costs a Godot bake step instead of a copied function. Workers do not
  bake (ADR 0140), so such a step is built on a branch and proven in the landing package's bake.

Decisions 6 and 8 were put to the user as questions on 2026-12-02. The user said "continue", and the coordinator took the
recommended answer to both (yes). The user can still overrule either.

## Sources
FIX.800; the one-writer audit of 2026-12-02 (F1-F14, Part 2, kept with FIX.800's evidence); FIX.792-798; AGENTS.md principle 1; ADR 0034, 0041, 0042,
0140, 0172; the coordinator's message of 2026-12-02 relaying the user's words.

Later the same day the user confirmed decision 8 ("design checks: agreed"); decision 6 stands as taken while the user asks what
"old" world files means (answered: files a bake wrote before the code that reads them changed, told apart by a stamp, not by age).
