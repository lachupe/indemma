---
id: "FEAT.715"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"scenario": "play server: spam and trade plans pass with the real client; ctest covers the list and its states"}
worker_size: "large"
topic_plan: "self"
fast_check: "indemma-libs test of the command list"
deep_check: "play server plans with the real client"
stage: "in-progress"
branch: "feat/715-step5-checks-1226"
worktree: "mume3d-libs-715-step5"
stage_note: "Steps 3 (f61cd4f926f0) and 4 core (17c247a57f1c) handed over (held pending public indemma-libs push); starting Step 5 core half (unclear costly checks + deal ITEMS replay clear)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-libs-715-step5", "branch": "feat/715-step5-checks-1226", "started": "2026-12-26T09:55:55Z"}
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync", "Small fixes"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "inherit", "day": "2026-12-26", "sha": "indemma-libs:52ec2eb8b448", "verdict": "land", "check": ["indemma-libs:TestCommandFlow", "indemma-libs:TestCommandList", "indemma-libs:TestCommandRunner"], "source": "storage/small-fixes-1225/review-715-step7.md", "topic": {}, "recorded_by": "unregistered"}
---

# FEAT.715 — One owner for the channel to MUME: who may send, in what order, and which reply answers which command
## Goal and scope

The user, 2026-12-21, on FIX.1331 (a second trade click can buy twice):

> We need a general whole concept for communication. How to send commands out, how to wait and expect responses, what to do in the meantime.
> Who and how OWNS the communications channel, i.e. If the fight starts, noone should disturb the player with automatic examines, stats, scores etc. 250ms per command already limits the player to 4 commands per second.
> Shall we start an extra session refining on communication in mume in different dialogs and UI in general?
> Mume often responds in unknown, twisted ways. Like just "Ok.", but was this ok for your command or for something player just typed?
> How to "expect" a reaction", how to "check" command landings?

Outcome: one written concept, decided with the user, and then one owner in the code that every typed line, button, dialog and automatic
read goes through. No code before the concept is decided.

Questions to settle: who owns the channel; the order between the player's lines, buttons and automatic reads; what a fight stops, holds or
drops, trade steps included; the pace; how a reply is matched to its line; what a dialog shows while it waits; what happens when the answer
is unclear or never comes; how a command that costs something is checked before it can be sent again.

What exists (read 2026-12-21):
- ADR 0121: multi-step commands and their replies belong to the core. mumeproto/CommandRunner.cpp runs trades and quiet reads one at a time
  and counts the prompts still owed (`m_owed`), but only the quiet reads use the count; `judge` does not (FIX.1331).
- src/runtime/session/session_gate.gd `auto_wait` (FIX.714) holds automatic commands during a fight in the room and for 5 s of quiet after.
- src/runtime/session/command_sink.gd sends the player's lines; quiet_read.gd the reads; trade_state.gd the trades. Three ways out.
- CombatLines, TradeLines, CharFollowers and CharConsider each keep their own queue of what they expect.

Fact and owner: which line a reply answers; owner to be decided here.

## Acceptance

- The concept answers every question above and is recorded as an ADR with the user's decisions.
- Follow-up tickets name each sender and reader that moves to the one owner; FIX.1331 is fixed by it or before it.

## Validation

The user's word on the concept. Recorded sessions with typed lines between a dialog's commands, a fight's rounds and a bare "Ok." as its test cases.

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: a session of its own to work the concept out with the user, if the user agrees.
Blockers / unverified: whether MUME ends every reply with exactly one prompt, and what paces commands on MUME's side.

## Taken over from FIX.1331, 2026-12-22

After a refused cast, practise, list or label the next answer must name its own command; CharConsider keeps its target when a stranger`s line and a prompt come first. Shared topic with the session Game UX/UI, which also has the user`s words on it: one ticket, one ADR, no code before the user decided the concept.

## From Game UX/UI, 2026-12-22

Fixed by the user on 2026-12-21 in that session: walking and flee always go, warnings never stop them ("Well, such is the way. The game is harsh"; on flee "this is correct. Keep it as it is for now"). So a player`s step or flee is never held behind an automatic read, a trade step or an unanswered command. FIX.714 (automatic commands wait out a fight) stands. Further private guesses to replace: TargetBar`s pending list for assist and rescue (5 s) and the mode cells` 5 s. Proposed, not decided: one state per command (waiting to go, sent, answered, refused, unclear, no answer); a button dims while its command waits; unclear is never shown as failed; a command that costs something stays locked while its answer is due and a timeout alone does not offer it again; a dialog`s read stopped by a fight says so and keeps its last content with its age. Proposed order: flee and steps, the player`s other lines and buttons as pressed, a trade step already begun, automatic reads last. Split: the C++ libraries session (mume-c6) leads this ticket and takes the concept to the user; Game UX/UI reviews the UI part and later takes the HUD senders as their own ticket.

## From the UX session, 2026-12-22

The user has said nothing about this ticket itself in the UX session. Their words there that bear on it, 2026-12-21, answering the UX review: - On "a step by key gives no warning of known dangers": "Well, such is the way. The game is harsh". - On "flee is easy to trigger by accident; Space, F and Keypad 0 always send it": "this is correct. Keep it as it is for now." Read by the UX session as: a step or a flee by the player is never held, by a warning, an automatic read, a trade step or an unanswered command. Agreed split with the session "C++ libraries review and sync": they own the core half (<storage>/topics/feat-715/concept.md) and FIX.1331; the UX session owns what the player sees and does while a command waits, is refused, is unclear or is held (<storage>/topics/feat-715/ui.md). One ADR at the end, no code before the user decides. Started before this note: nothing on the channel. Branch fix/slot-keys-1221 (FIX.1397, a slice of FEAT.370) changes key bindings and the quick action buttons only. States the dialogs need (proposal): the seven named by the core half (waiting, held, sent, done, refused, unclear, no answer), plus "dropped" for a command that never left, and with each state the sender, the reason, and whether the command may have taken effect.

## Correction, 2026-12-22

The user said nothing about this ticket to Game UX/UI. The user`s words quoted above were about walking warnings and flee. That a player`s step or flee is never held behind anything is that session`s reading of them: a strong proposal, to be confirmed by the user with the concept. The session that got the user`s detailed message on this topic is still being looked for.

## From Client, 2026-12-22

A new sender is coming on feat/client-script-1221 (not landed; FEAT.580 player scripts, FIX.1380): a player`s script sends through SessionController.sink.send, at most 20 lines and commands a second for all scripts together, only while SessionGate.playing(). No rule about fights and no matching of replies; what is decided here would apply at src/runtime/app/client_scripts.gd send_from and command_from. The user did not write to that session about this topic.

## From Play server, 2026-12-22

The user's words in this session that bear on this ticket, verbatim and complete: - 2026-12-21, on testing: "Well, we are directly involved 😉 I will be there, at the machine. I also would like to see live log in some way, if possible, on status board, for example. It's not that i want to completely pass it off to you. I just want to cut all edges - definition of test, plan for test, execution of small test. And much more importantly - ways to access internals of the engine, internals of the communications with mume. Access the data flow, coherently. Adjust it, react." Said of a test tool (FEAT.707), not of who owns the channel. - 2026-12-21, later: "So, when you test like this, can you also test the UI reactions, where the game places each line etc? Like would it be possible to test shop, pracing, inventory? My BIGGEST concern is handling of the mume responses, which are ambiguous or in the spam." What exists, branch `feat/707-play-server` (not landed, not pushed): a test tool only. `tools/play_flow.gd` subclasses the client's `link.decoder` when the tool starts the client and records each package; the game has no hook of its own. A relay stands between client and MUME for live tests: it refuses lines and never adds any by itself; a test's `send` goes out through the client. No game code on the channel changed. Evidence, real client against the stand-in with lines from the live recording of 2026-12-21 (plan `tools/play_tests/spam-in-replies.txt`): - "The lamp-lighter snuffs a lit street-lamp." and its prompt before the answer to the client's own `prac`: the line is hidden from the player, taken as the answer, and the real table goes to the main tab. Inside the answer it is hidden too. - "You are hungry." before the answer: shown, but the table goes to the main tab. - Arrivals and departures: right. - In a clean read the line with `<status>` ("You have -1 practice sessions left.") is shown in the main tab. So a prompt does not end the reply of the command that waits: MUME sends one after unasked lines as well. Seen in that recording after each of them. Filed as FIX.1406 before this ticket was known here; it is a case of this ticket and waits for its decision. What live tests need from one owner of the channel: - for each line sent: who sent it, its state, and which lines were taken as its answer and why, readable from outside (a signal or a package), so a test can check it; - one place where every line leaves, so the record misses none; - no line sent again by itself after a silence: the relay may have refused it, and it allows 20 lines in 10 seconds.

## Correction from Play server, 2026-12-22

The relay does put in three things of its own: a line a person at the test tool types with `line` goes straight to MUME, past the client; a refused line is answered to the client with '[play server] not sent: ...'; compression (MCCP2) is declined. Prompts, counted: 42 of 43 unasked arrivals, departures, hunger, thirst and lamp lines in the recording are followed by a prompt before the next command; hunger and thirst come together with one.

## Concept ready, 2026-12-22

Core half: <storage>/topics/feat-715/concept.md (first page and seven decisions for the user, then rules, steps, evidence). UI half: ui.md. Tests and wire evidence: live-tests.md. In review by Game UX/UI and MUME Testing; the decisions are with the user. No code before they answer.

## Review by Game UX/UI, 2026-12-22

ui.md section 6, seven objections, all taken into concept.md: a waiting costly button is dropped by a step, flee, fight or a line that touches the player`s things, and after a few seconds; Give and Drop never wait in a fight; the lock after an unclear purchase ends after about 10 s even where no check was possible; done always carries its ground; a stopped series gives three numbers; pretype is told to the user.

## Decided by the user, 2026-12-22

ADR 0520. All seven recommendations and pretype, with three changes of the user`s: the lock lasts at most 5 s; one queue, first in first out, so no button ever waits behind other lines (the waiting costly button of concept.md and the objections 1 to 3 of ui.md section 6 fall away); a list answer is kept whole for its window. Order of work: concept.md section 3, first FIX.1406.

## HUD half filed, 2026-12-22

Step 6 of concept.md (buttons and windows show the state of their own command) is FEAT.719, by Game UX/UI. It waits for step 2: ids and MMapper.Command.State. The client half of FIX.1331 is an interim until then: a costly action is given up after 6 s and only its own button is locked.

## Step 2 built, 2026-12-22

indemma-libs feat/715-command-list-1222 @ 1279413ae8b95c3ae15cee7e5972443d13a47fdd on 0a87f154: one list of all lines to MUME (CommandList), MMapper.Command.State and Drop, the runner uses it; m_sent, m_owed, ahead and the 3 s rule are gone. Worker's run: 35 of 35 suites. Contract: <storage>/topics/feat-715/command-state.md. A fresh review is running. Decided here: when a keeper answers mend or resize in unknown words, the list says unclear (ADR 0520: a costly command is done only by its own words); Trade.Operation keeps its done with the keeper's words until the windows read the list (step 6). Not covered: no recording replayed, nothing live. The fork needs the same calls in its parser.

## Review of step 2, 2026-12-22

Fresh review: FIX FIRST (<storage>/topics/feat-715/review-step2.md). Found sound: nothing is sent twice, lost, held or reordered by the core, no password leak, FIX.1406, 1331 and 1330 hold. Decided by this session within ADR 0520, reversible: a dialog's step waits for its own words until the 5 s end, though the list says unclear at once; words that fit an older unclear purchase and a newer one settle neither. Written into concept.md 1.5. Repair under way on the same branch.

## Note 2026-12-22

Contract command-state.md checked from the UI side; the libraries session takes all three points: dropped only when the line can no longer reach MUME (tested with a stalled connection), otherwise unclear with mayHaveHappened; a refused count for a series; reason quote for a price question. The UI half waits for the SHA of the repaired contract.

## Step 2 repaired, 2026-12-22

057e8ef9a74d272991d3df874662607ecea65f8b: all review findings and the three points from Game UX/UI. Worker's run 35 of 35; its new tests fail on 1279413a except three it names. Second look at the judging code by this session: LAND. Found on the way and fixed: a retire is now read as leaving the game. For the landing: the protocol spec says 4 s for hidden reads in three places (4507, 4591 with '4.25 seconds' below, 4605), now 5 s; and needs the module MMapper.Command. Next: join with fix/review-batch-1222, then FIX.1332.

## Note 2026-12-22

The core half is ready: indemma-libs feat/715-command-list-1222 @ 057e8ef9a7, reviewed twice, contract corrected (<storage>/topics/feat-715/command-state.md): dropped only while the line cannot reach MUME, refused count, reason quote, 'fits two commands' leaves both unclear. The UI half (ui.md) starts after merge/client-1222 has landed, because both change the buttons and the console.

## Step 2 joined with the review batch 2026-12-22

indemma-libs fix/1332-new-session-1222 @ 8616a94ea431fc6ea462a616a0384b0c87b37935 holds FIX.1406, FIX.1330, the review batch, step 2 and FIX.1332. MMapper.Command.State is unchanged in shape. The protocol text is section 38 on the client branch docs/command-list-protocol-1222 @ d63f5da32b.

## Note 2026-12-22

UI half: build on indemma-libs fix/1332-new-session-1222 @ 8616a94e and the client branch docs/command-list-protocol-1222 @ d63f5da32b (name list, Session.State frames, commandState in the decoder, protocol text section 38; do not make them again).

## Note 2026-12-22

The libraries' tip is now indemma-libs fix/1406-coloured-tell-1222 @ 3b9f3ba4 (replaces 8616a94e and 057e8ef9); the client side is docs/command-list-protocol-1222 @ ffd87fb596. The UI half starts on these once Client's bundle has landed.

## Input for step 4, 2026-12-22

MUME Testing: the client asked for prac in the same instant as the reply to its read before, and the core refused it as not idle (500 ms after the last sent line). Today the client must ask again. To settle in step 4: a hidden read asked within that half second waits its turn in the queue instead of being refused; a fight or the player's own lines still go first.

## Handover to the laptop, 2026-12-22 09:25

The user moves this session from arch to the laptop. Full handover: `<storage>/topics/feat-715/HANDOVER.md` on the test machine. Landing with Orga after the bake, in this order: client ffd87fb596, indemma-libs 3b9f3ba4, MMapper d7b464aa. Then record the reviews, close the tickets, and go on with steps 3, 4, 5 and 7. All work is pushed.

## Remaining steps, 2026-12-22

Steps 1 (FIX.1406) and 2 are built and with the coordinator. Step 6 is FEAT.719 (Game UX/UI). Not started, for a later session, on the main that holds client ffd87fb596, indemma-libs 3b9f3ba4 and MMapper d7b464aa. Rules: ADR 0520 and `<storage>/topics/feat-715/concept.md`; message shape: `command-state.md` there. - Step 3, the text readers ask the list "whose answer is this?". Cures: after a refused cast, practise, list or label the next answer is taken for it; consider loses its target when a stranger's line and a prompt come first. Deletes the private queues in CombatLines, CharFollowers, CharConsider, ContainerLines, ExitLooks, ItemLines and TradeLines. Touches `mumexmlparser.cpp`, where sent lines go to the readers; the MMapper fork carries its own copy and needs the same change (`fork-port.md`). - Step 4, the rules for fights, quiet and priority move into the core. One queue, first in first out, for all the player sends; scripts next; a dialog's next step and automatic reads only when no line is unanswered, reads also only without a fight and after quiet (FIX.714). A fight, a step, a flee or any line that touches the player's things stops the unsent rest of a series with three numbers (done, unclear, not sent); talking and looking let it go on. A hidden read asked within half a second of the last sent line waits its turn instead of being refused (see "Input for step 4"). Deletes QuietRead's queue, `SessionGate.auto_wait` and TradeState's timers. Changes the written rule in `docs/specs/mmapper_frontend_protocol_spec.md` that any player line stops a trade. - Step 5, a check after costly commands whose answer was unclear: purse (`info`) and pack (`inventory`) for buy, sell, mend and resize, `prac` for practise, leaving the game for rent. Only for buttons and dialogs, under the rules for automatic reads. The lock ends 5 s after the command left, whatever the check says; then "Buy again" with its warning. A closed window still gets its result in a notice and the Log. Buying more than one piece asks once. Deletes the "failed" and "cancelled" ends that may be false. - Step 7, the limit for scripts and #actions: at most two unanswered lines at a time, both together, not held in a fight; more than ten waiting stops the script with a message. Replaces the cap of 20 a second. Order: 3, then 4; 5 and 7 need 4. Open: the live test (`live-tests.md`, question 5 of the concept) waits for a time from the user; the steps do not depend on it.

## The user's answers, 2026-12-22

On the live test with their character: "later". No date, still open; do not run it and do not ask again for now. On the author name in the public indemma-libs: "ok" to `lachupe` for new commits only; set in the checkouts on both machines, history and 3b9f3ba4 unchanged.

## Step 5 and the client's stale list (FIX.1512), 2026-12-22

Border, so that the refresh has one owner: step 5 checks only costly commands whose answer was unclear, by reading `info` and `inventory` in the core; the result reaches the client as an ordinary MMapper.Char.Inventory. That the rows of a window are out of date after a deal is the client`s fact, and after a clear deal the client asks for the listing. When step 5 is built, the client`s own ask for the unclear case goes. The read should be a quiet one: the core turns the pages of a long list itself, while a visible `inventory` leaves the pager open and every trade is refused meanwhile. Sent to the UX session, which leads FIX.1512.

## Late client after a deal, 2026-12-22

By reading: FrontendPublishers clears the held item listings (ReplayScopeEnum::ITEMS) at an item event and at an item command, not at a deal, so a client that attaches after a sale can get the listing from before it. To do with step 5, with a case in TestPager`s replay test. TestPager has a hidden read over a pager for `equipment` only; add one for `inventory`.

## Independent review 2026-12-26 · indemma-libs:f61cd4f926f0 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:f61cd4f926f0
- verdict: land
- check: indemma-libs:TestCommandFlow, indemma-libs:TestCommandList, indemma-libs:TestExitLooks, indemma-libs:TestItemLines
- source: storage/small-fixes-1225/review-715-step3.md
- recorded_by: unregistered

## Independent review 2026-12-26 · indemma-libs:17c247a57f1c · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:17c247a57f1c
- verdict: land
- check: indemma-libs:TestCommandFlow, indemma-libs:TestCommandList, indemma-libs:TestCommandRunner
- source: storage/small-fixes-1225/review-715-step4.md
- recorded_by: unregistered

## Independent review 2026-12-26 · indemma-libs:833e8a6a56c3 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:833e8a6a56c3
- verdict: land
- check: indemma-libs:TestCommandFlow, indemma-libs:TestCommandList, indemma-libs:TestCommandRunner, indemma-libs:TestPager
- source: storage/small-fixes-1225/review-715-step5.md
- recorded_by: unregistered

## Independent review 2026-12-26 · indemma-libs:52ec2eb8b448 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:52ec2eb8b448
- verdict: land
- check: indemma-libs:TestCommandFlow, indemma-libs:TestCommandList, indemma-libs:TestCommandRunner
- source: storage/small-fixes-1225/review-715-step7.md
- recorded_by: unregistered

## Handover 2026-12-27

All core steps landed on indemma-libs origin/main (8076c92517): Step 3 (f61cd4f), Step 4 (17c247a), Step 5 (833e8a6), and Step 7 (52ec2eb), merged in 36b1780. Worktrees mume3d-libs-715-step3/4/5/7 and local branches removed. Next: bump external/indemma-libs in MMapper (from 780a841e), sync data/protocol/protocol_vocab.json in mume3d, then implement mume3d client halves for Steps 4/5/7 and FEAT.719 (Step 6 HUD).
