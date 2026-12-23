---
id: "FIX.1512"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UX & UI track: finish and land"
verification: {"scenario": "Two helms, one taken away, no new listing: the next command takes the helm the player clicked, or nothing is sent and the window says why"}
topic_plan: "self"
fast_check: "tests/inventory_actions_smoke.gd"
deep_check: "tests/char_items_smoke.gd, tests/inventory_model_smoke.gd, tests/shop_window_smoke.gd"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["char_items_smoke", "inventory_actions_smoke", "inventory_model_smoke"], "source": "side-session notes 2026-12-22 and 23: review-1512.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["UX & UI track session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "carried-doubt-1222"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "carried-doubt-1222", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:38Z"}
---

# FIX.1512 — Inventory window: Sell and Offer use the places of before a deal until the list is read again
## Goal and scope

Request: the user, 2026-12-22, asked whether it should be fixed: "What is wrong with the inventory? Align with C++ and testing sessions".
That ordered the alignment, which is done (below). The yes to build is still to come.

The fault: the client works out which "helm" or "2.helm" to name from its own copy of the carried list, and the copy is often older than the
last change. With two things of one word the next click can sell, drop, give or wield the other one. A thing with no namesake is never at risk.
Where: after a deal or a meal; after every get, remove and receive, as MUME lists a new thing first (109 of 120 cases in recorded play) and
the client adds it last; in the shop window after any change that is not a deal. In a fight no automatic listing goes, so it stays wrong longer.
Seen by reading and in the logs, not reported from play.

Outcome: the client never sends a word that may mean another thing. While its list is in doubt it holds back only things that have a namesake
and says why; everything else goes on, also in a fight.

## Agreed proposal, 2026-12-22 (UX & UI with the C++ session and the Tests role)

1. One owner of "the carried list is in doubt": `CharItems` (carried_doubted, beside _doubted for containers). Set by a deal, by a costly
   operation that may have gone through, by an item event that moves a carried thing (a gain too: 11 of 120 were not listed first), and by
   MMapper.Char.Command (CharItems.command_observed) for eat, butcher and cook unless refused. Theft, burning out and crumbling give no sign,
   so the poll stays. Cleared only by a whole listing, never by a
   cut one. FIX.1511's flag in TradeWindows moves there; both windows read it.
2. One place asks for the list, whether the shop is open or not, by a quiet read (MMapper turns the pages; a refusal is asked again).
3. In doubt, a word that another carried thing also answers to is not sent: Sell, Offer, Mend, Resize, drop, give, put, wear, wield, use. The
   window says that it reads the inventory again. A word with no namesake goes, by this rule (the Tests role):
   - something was lost: a word no other carried thing answers to goes;
   - something was gained and its name is known: only if the new thing does not answer to the word either ("helm" names the helm just received);
   - something changed and nobody knows what (an unclear operation, a theft seen otherwise): nothing is named until the listing.
4. `InventoryModel` puts a gained thing first, as MUME mostly does (11 of 120 were not first: look at them before building; if a rule explains
   them, use it). It never switches the guard off: after a gain namesakes stay in doubt until a listing.
5. Core, FEAT.715: it publishes the listing and the deal and does not judge the client's rows. Step 5 reads purse and pack only after an UNCLEAR
   costly command; when it is built the client stops asking in that case. A clear deal stays the client's to read again. Step 4 will queue a read
   asked too early, and the client's asking again goes then. Nothing is built twice.
6. Core events for eat and drink are not needed (item 1). Once FEAT.707 is on main, on this ticket's branch: the stand-in lists a new thing
   first, knows "2.helm" and says "You don't have that" (about 20 lines in tools/play_server/stand_in.py), a keeper with sell with recorded words
   after it, and one plan under tools/play_tests, run only by `tools/play_server.py check NAME`.

Order: FIX.1511 lands with or after the Client branch; this ticket builds on it, one branch, no core change, no bake.
Needs indemma-libs 3b9f3ba4: an older core can end a quiet read on somebody else's line.

## Acceptance

- In every row of the test table the thing the second command takes is the one the player clicked, or nothing is sent and the window says why.
- After get, remove and receive the next word is right, or held back until the listing; never wrong.
- With the shop closed the list is read again too (FIX.1511 asks only while the shop is open), and nothing stays held back once it has come.
- In a fight a thing with no namesake can still be used, dropped and wielded.

## Validation

`tests/inventory_actions_smoke.gd` check_counted_anew(), designed by the Tests role: a small MUME in the test with its own ordered list resolves
"helm" and "2.helm" and takes the thing out; one table, no listing fed between the two commands: sell from the menu, by drag and from the shop
window; drop, give, put, wear; get, remove, receive; the same typed by the player; a stack sold whole; refused; partly sold or unclear; a second
Sell before the first is answered. The first row must be shown red on the old code once. Fed synchronously, fast tier.
Two rows added by the Tests role, both red before the fix: one helm carried, another received, Sell on the old one; two sold in one go and the
second refused. `tests/char_items_smoke.gd`: every cause sets the doubt, only a whole listing clears it (not a cut one, a peek, a container's).
`tests/inventory_model_smoke.gd`: where a gain goes and what a loss does, by `tests/fixtures/carried_order.json`: about six cases cut from the
logs (before, MUME's line, after, source file), with at least two of the 11 exceptions, which must come out in doubt and never wrong; no names
of other players, prompts or chat. `tests/shop_window_smoke.gd`: only the shop's own door, 3 or 4 checks. All fast tier.
The play server's plan is run by name before a hand-over and with all plans before a release; the line in the release checklist is for the owner
of FEAT.707. It is no condition for landing.
The Tests role reads the test when it stands.

## Decisions and evidence

- Table of commands with the lines of code: side-session notes, carried-numbers-1222.md. Answers of both sessions of 2026-12-22, in items 1 to 6.
- Not settled: whether things inside a pack ("2.helm" in a container) have the same fault; to be looked at with the build.

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: none
Implemented: nothing
Next action: the user's yes; then build after FIX.1511
Blockers: the user's yes

## Wider than Sell, alignment under way 2026-12-22

The user: "What is wrong with the inventory? Align with C++ and testing sessions". Alignment first, no yes to build. Findings by reading: the client works out "2.helm" from two copies of the carried list. The inventory window corrects its copy after drop, give, put and wear, but not after a deal or a meal, and adds a new thing last where MUME lists it first (109 of 120 cases in keep/info/logs), so every get, remove and receive leaves wrong numbers until the next listing. The copy of the shop window hears no item event at all. Automatic listings do not go in a fight, so there the wrong number stays. Harmless for a thing with no namesake. Proposal and questions sent to the C++ session and the Tests role; the agreed text comes here.

## Split confirmed by the C++ side, 2026-12-22

Answers to carried-numbers-1222.md, by reading on libraries 3b9f3ba4. The client (CharItems) alone knows that the carried list is out of date and asks after every clear change; FEAT.715 step 5 reads only after an unclear costly command. No new item event for eat, drink or butcher: MMapper.Char.Command already tells them (CharItems.command_observed), doubt on any status but refused. Ask by QuietRead: the core answers the pager and publishes the list once, whole (TestPager quietItemsTest, for equipment; needs 3b9f3ba4 on main). A gain is first in 109 of 120 cases, so it sets the doubt for namesakes as well. Theft, burning out and crumbling have no signal: the poll stays. Play server: things first, `N.word` and the refusal are about 20 lines in stand_in.py, to be built with the fix after FEAT.707 is on main. This replaces point 4 of the note above for get, remove and receive.

## Play server follow-up, 2026-12-22

Filed as FEAT.732: keeper with sell, numbered things and a pager in the stand-in. Its first point (order and numbers) may be built with this ticket.

## The user's yes 2026-12-22

Asked "Build the agreed inventory fix (FIX.1512)?", the user answered on 2026-12-22: "Yes, build it" (relayed by the session "Wrapping up"). Told what will be noticed: things that share a word are held back for a moment and the window says it reads the inventory again; things with a word of their own keep working, also in a fight; the list is read again in the background, whether a shop is open or not. A build that differs from this is reported before it lands.

## Built 2026-12-22

fix/carried-doubt-1222 on FIX.1511, by a worker and this session; not compiled or run. The exceptions have a rule: MUME always lists the newest first (1746 of 1750 listings once every way of gaining is counted). Containers: a rare left-over case, to get its own ticket. Beyond the ticket: things all alike in name and condition keep their word (potions in a fight); a get whose answer was not seen holds only the word it asked for; Fill at a well uses the same words. As built the wait is about 5 s or more, since the read waits for the gate of automatic commands, and in a fight it does not go.

## Two reviews 2026-12-22

HOLD at cd849e7b17 by a fresh reviewer and by the Tests role: the two rules added after the build could name another thing (an unseen "get broad" and a sword; two pouches or helms of one name), a thing taken off was held for a whole fight, the wrong row left after a loss, a late list held everything. All mended in the next commit with the rows both asked for; both look again. MMapper always sends the full verb, by reading ItemLines.cpp. Left: Fill at a well goes away while in doubt without a word why; lists of a core without quiet reads.

## Tests role, second look 2026-12-22

The three earlier points are mended. One more must-fix, mended in the next commit: the windows are told when a command that moves things starts and ends (the shop kept the old word on a drawn row). The lines of a get all no longer count for a later get. MMapper ends an unanswered command as unknown after 15 s (ItemCommandTracker::expire), so nothing is held for good. Godot runs still to come.

## Independent review of the repair 2026-12-22

HOLD at 381c9eda2b for two points, both mended in the next commit: only things called potion or scroll, food and herbs count as equal (not flasks, vials, letters or maps); a recited scroll leaves the list at the cast event that says it dissolved. Left on purpose, never names a wrong thing: in a fight a prompt can end a get or remove before its own line comes; then everything is held until the fight is over. It would need the late line to settle the earlier command. Also left: finds of a butchering that ends after the listing. "Used in a fight" in acceptance 4 was refused before this ticket too.

## The limit in a fight, counted and removed 2026-12-22

Asked for by the session Wrapping up, because "a word of its own keeps working, also in a fight" was promised to the user. Counted in 364 recorded logs (scripts in <storage>/client-1222/: final.py, silent.py, silent2.py, silent3.py): 406 get or remove typed in a fight, 248 answered with a line that names the thing, 62 of these (one in four; the commit message says one in five, from a first count) only after one or more prompts. In 30 of the 62 the fight went on, in 12 for more than ten prompts, at most 55. The old rule held every carried thing in the inventory window for all that time. Cure in 129f1892be: such a get waits for its own line, at most 5 s (the limit of ADR 0520), then the words are back in the same fight. Ground: of about 6,400 get and remove typed, 3 brought something without a line MMapper reads (an amethyst prised from a recess twice, a crank unplugged once), none in a fight. "You stop using something." (5 of 15,863 lines, none in a fight) still leaves no word sure. Held at all: only the inventory window (with its $item field), the shop and Fill at a well; quick buttons, the action bar, keys and typed lines never ask for this word. A quiet reading in a fight is ruled out by ADR 0520. R4 of the review (drink) is mended in the same commit; quaff has its own ticket. Nothing compiled or run yet.

## Review: LAND once the Godot runs are green, 2026-12-22

The independent reviewer at 129f1892be, by reading; only the wait went from 5 to 8 s after it, as asked. It is not recorded as the closing review yet: that comes with the green runs. Corrected numbers: things that came by another line than MMapper reads are about a dozen in the 364 logs, not 3 (gems detached from a recess 10 times, a crank once, perhaps picked flowers once); after one of these only a namesake could be mixed up until the listing. My filter in silent2.py was too loose; the reviewer checked the claim in two other ways, over 7,811 typed commands and 4,129 pairs of listings, and found no silent get. Timed: of 2,059 answers after a prompt two real ones took 5.24 and 5.52 s. Still to do: the first row red on the old code, then the runs.

## Waits for the user's answer, 2026-12-22 16:42

The user has not yet said whether this may land with the wait of at most 8 seconds in the inventory window. Compile and tests may run when arch is free; no PLEASE LAND before the answer comes through the session Wrapping up.

## The user's yes, 2026-12-22

Asked by the session Wrapping up: "Can the inventory fix land with its short wait, once tests pass (FIX.1512)?" The user, 2026-12-22, as relayed by that session: "Yes, land it". Agreed to: after a get, clicks in the inventory window and the shop wait for the answer of MUME, 8 seconds at most; items that share a word wait until the list is read again, in a fight until it ends; quick buttons, the action bar, keys and typed commands always work; the draw and quaff gaps stay until FIX.1520. This lifts the hold noted at 16:42. Conditions before PLEASE LAND: the first test row shown red on the old code, all named tests green on the tip, the Tests role reads the runs, it lands after FIX.1511, and indemma-libs 3b9f3ba4 is on its main. If a test forces a change in what the player notices, back to Wrapping up first.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: char_items_smoke, inventory_actions_smoke, inventory_model_smoke
- source: side-session notes 2026-12-22 and 23: review-1512.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
