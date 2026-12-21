# 0520 — One queue to MUME, owned by the core; an answer is matched by its words, then the empty line, then the order
Status: accepted
Date: 2026-12-22   Decided by: the user
Tags: protocol, mmapper, input, hud   Tickets: FEAT.715, FIX.1331, FIX.1406, FIX.1409

## Evidence
The user, 2026-12-22, on the seven recommendations of the FEAT.715 concept: "decisions - as you recommend". And:

> There is one queue with events. [...] One of the actions comes in first. You clikc in dialog - its in the queue, queue sends out.

> the buy button may be locked until the situation is clear, i'd say 5 seconds, not 10 though

> yes, but then there is a multiline output only inventory needs.

## Context
MUME does not say which command it answers, and unasked lines bring prompts too. The client and the core guessed in many places, each
with its own timer; a second click could buy twice. Recordings show one command per 250 ms, one prompt per line sent, and an
empty line at the start of nearly every unasked block and of almost no answer.

## Decision
- **One queue, one owner.** Every line to MUME goes through one list in the core: id, sender, state, reason, answer lines. First in, first out.
- **Never held:** the player's steps, flee, typed lines and buttons, costly ones included. They leave at once, in the order given.
- **Whose answer:** 1. the words of an open command; 2. a block starting with an empty line is unasked, is shown and answers
  nothing; 3. otherwise the oldest open line. A list (inventory, a shop's goods) is one answer over all its lines and pages; a line that
  is not part of it is shown.
- **States:** waiting (with its reason), sent, done, refused, dropped, unclear. Done says by what: words, state or order. A late answer
  corrects the state.
- **What costs something** (buy, sell, mend, rent, practise, give, drop) is done only by its own words or by a change in purse, pack or
  character. Otherwise it is unclear and the game looks for itself. The client never sends it again by itself.
- **The lock:** only the pressed button is locked, until the matter is clear and at most 5 s after the command left. Then "Buy again" with the
  warning that it may buy twice. The link ping decides between "no clear answer" and "MUME is not answering".
- **A series** (selling several things) stops at a fight, a step, a flee or any command that touches the player's things, and says how many
  are done, unclear and not sent. Talking and looking let it go on.
- **Scripts and #actions** together have at most two unanswered lines.
- **Automatic reads** go one at a time, only in quiet, never in a fight (as in FIX.714).
- **A closed window** does not end a command that has left: its result comes as a notice and in the Log.
- **Buying more than one** asks once.
- **`pretype`** (MUME's prompt for each line typed ahead) is switched on at login.
- One live test with the user at the machine, reading commands only: ping order, prompts of lines typed ahead, order in a crowd.

## Why
MUME keeps the order by itself, so holding the player's lines gains nothing. Old recordings: taking the first output for the answer is
right in 85 % of reads, empty line and order in 98.5 %. MUME answers at once as a rule; a rare freeze must not lock the player out.

## Consequences
- Refines 0121: the core owns every line, not only multi-step commands. Bounds the amount an #action may send (0156).
- The private queues of the readers, the client's own timers and pending lists go, step by step, as the concept lists them.
- `pretype` is a setting of the character and shows in the player's other clients.
- Open: a purchase overlapped by other lines and most refusals of keepers were never recorded; they end as unclear.

## Alternatives considered
- A costly button waits until earlier lines are answered: dropped, it let a later command overtake it.
- Sending again after silence: that is how things are bought twice.

## Sources
FEAT.715; `<storage>/topics/feat-715/` (concept.md, ui.md, live-tests.md).
