---
id: "FIX.349"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.349 — Immobile room objects (bulletin board, mailbox, chessboard, chests, sarcophagi, fountains) are offered as loot in "On the ground" with Grab all; they should offer their own verbs
## Goal and scope

The user, 2026-11-02, from live play: "bulletin board, mailbox, chessboard, chests, sarcophagi, fountains and many others in
room content are not lootable. Immobile, but interactable." The client lists them as ground loot. Seen in the live test at
The Crown of Arnor Inn (#3926): a click on the room's objects opened "On the ground" with Bulletin board and Fireplace and a
"Grab all" button (storage/play-test/out/shots/07-click-innkeeper.png on the desktop); neither can be taken.

Owned paths: src/runtime/hud/ground_loot.gd and loot_dialog.gd (what the stack offers), the thing card's verbs for objects
(src/runtime/hud/thing_card.gd, SubjectVerbs), the object classification (data/items, the room's object lines).

## Acceptance

- A fixture (an object MUME will not let a player take) is not in "Grab all" and not offered Get/Take; it shows its own verbs:
  read (bulletin board, signs), open and look in (chests, sarcophagi, mailbox), drink (fountains, wells), examine (all).
- How a fixture is known is one rule, from the item database and MUME's own refusal ("You can't take that"), kept as the
  keepers' roles are (observed live, marked); never a hand list of names in the click code.
- Taking something real from the same stack still works; Grab all takes only what can be taken.

## Validation

A rule test over the classification (a fixture never reaches Get) and a live check at a room with a board and a chest
(tools/live_play_driver.gd: press the object, read the offered verbs and the Log).

## Decisions and evidence

Related: FIX.347 (the same room's innkeeper stands on the board), the thing card and ground loot landings of FEAT.24.

## Handoff / resume

Updated: 2026-11-02 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: seen live only
Next action: a worker finds how objects are classified today and where fixtures can be told
Blockers / unverified: which objects MUME reports as untakeable in MMapper's room data (Room.Contents flags)

Partly fixed 2026-11-03 (fix/play-test-bugs-1102-2 6f8b308e5): the item data has a "fixture" category (bulletin/notice board, mailbox, chessboard, sarcophagus, fountain, fireplace, altar, board,
chest/coffer: data/items/categories.json, rules first), a loot row carries `fixture`, a click on a fixture's row sends `examine <word>` and never `get`, Grab all is off for a list of
fixtures alone, the item card says "Fixture". Verified live at The Crown of Arnor Inn: the ground dialog lists Bulletin board and Fireplace, Grab all is greyed, a click on the board row sent
`examine board` (MUME's board listing printed) and marked the row "looking...". NOT done: the verbs per kind on the thing card (read for boards, open/look in for chests and sarcophagi, drink for
fountains), learning a fixture from MUME's refusal (the refusal's wording was not seen: try `get board` at the inn and copy it), chests that can be carried. Stays open for those.

Finished 2026-11-03 (fix/play-test-bugs-1102-2 d411fefe7), after the user's decision (a data list, not an automatic refusal reader; "if there is a mistake I will tell you in play"):
- data/items/room_objects.json: 864 lines of MMapper's room contents (the <contents> of 14,242 rooms: 4,380 distinct lines) that name something nobody can take, 572 fixtures and 292 features,
  sorted by a Sonnet reading through the batch tool (tools/room_objects.py, ~$0.39), checked against a first rule-based sorting (284 of 4380 lines differed; the reading won). FixedObjects
  (src/runtime/session/fixed_objects.gd) answers by that line or by the item table's fixture category. A fixed object is no loot row, no part of the heap or its labels, no Get; the room panel still names it.
- A fixture's card offers Examine and the verbs of its kind from the item data (read a board, drink a fountain, look in/open/close a sarcophagus); the category label reads "Fixed here".
- Refusal wording seen live ("You can't get a bulletin board."); not built, by the user's word. A mistake in the list is corrected there (data/items/room_objects.json, one line).
Verified live at The Crown of Arnor Inn: no heap or heap labels for the board and fireplace, the fireplace's card has Examine only; earlier: the ground dialog's fixture row examined, Grab all off.
Left for later: building the fixtures as props in the room (the list's `kind` says which), and verbs learned from MUME's replies. Closed on the user's word.

