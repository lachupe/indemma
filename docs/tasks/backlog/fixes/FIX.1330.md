---
id: "FIX.1330"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the parser of indemma-libs, given each faked line inside its speech element, publishes no fact; the same bare line does; a keeper's own answer still gives the price"}
worker_size: "medium"
topic_plan: "self"
fast_check: "indemma-libs parser test for speech"
deep_check: "indemma-libs ctest, all suites"
landed: "indemma-libs:0a87f1540912 2026-12-22"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "day": "2026-12-22", "sha": "indemma-libs:0a87f1540912", "verdict": "land", "check": ["indemma-libs:TestSpeech"], "source": "<storage>/topics/feat-715/review-1331-1406-1330.md", "landed": "indemma-libs:0a87f1540912 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1330 — Emotes, says and tells are read as game facts: another player can fake a rent, a death, a door, an item or a price
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: text a character says or acts out reaches only the communication readers, never the readers of game facts.

`MumeXmlParser` feeds every line to every reader (mumecore/src/parser/mumexmlparser.cpp, the block after `parseMudCommands`);
only the arrivals reader asks whether the line is communication, and it sees only elements closed on that line, not `openTags()`.
- `Bob stores your stuff in the safe, and helps you into your chamber.` as an emote: the state becomes `rented`, a running trade
  operation is aborted and new ones are refused until the next Room.Info (GameStateLines.cpp, `endsWith`).
- `Bob is dead! R.I.P.`, `Bob sends you sprawling.`, `Bob opens the gate.`, `Bob gives you a sword.`: a death, a bash on you, a door, an item.
- The socials `bite` and `give ... look`: a blow and an item received.
- `Bob tells you 'I give 900 gold for it'` during `value`: taken as the shopkeeper's price; also closed shops and inn offers.
- `Bob tells you 'Kili tells the group 'come''`: a group tell from someone else.
- A plausible `time` line in someone's text resets the clock.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: what a line of MUME's text is, owner mumecore/src/parser/mumexmlparser.cpp (one check before the readers, no per-reader guards).

## Acceptance

- A line inside a communication element, closed on the line or still open, publishes no game state, combat, item, door, follower, clock or need fact.
- Shopkeepers' and innkeepers' tells still give Shop.Deal and Inn.Offer; a player's tell never does.
- A tell that quotes a group tell stays a tell.
- The same facts from MUME's own lines are published as before.

## Validation

A parser test in indemma-libs that sends each line above inside its element and asserts that no fact package follows, and the same line bare. Before the fix, confirm from a kept capture that MUME wraps emotes in `<emote>`.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumetext.md`. M1, M2, M5, M6, M8, and `mumeproto-mumesync.md` 3 and 7. The readers were run and the missing check was read in the source. That MUME wraps every emote is plausible, not shown.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## The user's decision 2026-12-21

The user: "emotes, says and tells should be at least coloured or packed into XML tags. We DO know when it is an emote, say or tell. Make sure we place them into communications buckets accordingly." Settled: MUME`s help CHANGE XML lists say, emote and social among its tags, and mumetext/XmlElement.h already files them all under COMMUNICATION. The open doubt whether emotes are wrapped is gone; the parser must use the category before it hands a line to the fact readers. A keeper`s answer is speech too: only the shop and inn readers may read it, and only from the keeper.

## Fixed and reviewed 2026-12-22

Branch fix/1330-speech-is-no-fact-1222 @ 0a87f15409124bf464a34ef467344cacb579eafb, on FIX.1406's 72c4300d. Speech goes to no fact reader; the trade reader gets it only from a <tell> whose teller Room.Chars lists here as npc and no player of that name is here. Worker's run: ctest 33 of 33; the new TestSpeech drives the real parser, 96 of its 191 checks fail on the old code. Read in full by this session, which did not write it: no fault found; Log tags of keepers' lines are unchanged. Open, live: a keeper with a proper name (Angdil, Barliman) must be listed in Room.Chars under the name the line uses, else his price is shown as text but not read; a keeper is not read when the player is blind or in the dark; that MUME sends a raised hand as <social>. The MMapper fork needs the same calls in its parser. Lands after FIX.1331 and FIX.1406.

## Independent review 2026-12-22 · indemma-libs:0a87f1540912 · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: indemma-libs:0a87f1540912
- verdict: land
- check: indemma-libs:TestSpeech
- source: <storage>/topics/feat-715/review-1331-1406-1330.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
