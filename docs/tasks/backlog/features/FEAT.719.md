---
id: "FEAT.719"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "MUME Cockpit"
verification: {"test": "command_state_smoke: each state gives its button, mark and words; no HUD script keeps its own list or timer"}
topic_plan: "self"
fast_check: "command_state_smoke"
deep_check: "wave4_dialogs_smoke, menu_smoke, architecture_smoke in quick_gate"
stage: "in-progress"
branch: "feat/719-command-marks-1230"
worktree: "mume3d-command-marks-1230"
stage_note: "user 2026-12-30: looks good, with four marks"
assignment: {"session": "f50c2f20-4afb-5db1-b857-cac41e9b5c54", "name": "MUME Cockpit", "machine": "archalpha", "worktree": "mume3d-command-marks-1230", "branch": "feat/719-command-marks-1230", "started": "2026-12-30T11:32:00Z"}
implementers: ["MUME Cockpit", "f50c2f20-4afb-5db1-b857-cac41e9b5c54"]
review: {"reviewer": "independent reviewer (fresh context)", "day": "2026-12-30", "sha": "24c04deb1b0f", "verdict": "land", "check": ["command_state_smoke", "architecture_smoke"], "source": "reviews-719/review-3.md in storage", "topic": {}, "recorded_by": "f50c2f20-4afb-5db1-b857-cac41e9b5c54"}
---

# FEAT.719 — Buttons and windows show the state of their own command (HUD half of the one queue, FEAT.715)
## Goal and scope

Step 6 of the FEAT.715 concept (`<storage>/topics/feat-715/concept.md`), decided by the user on 2026-12-22 (ADR 0520):

> There is one queue with events. [...] One of the actions comes in first. You clikc in dialog - its in the queue, queue sends out.

> the buy button may be locked until the situation is clear, i'd say 5 seconds, not 10 though

Every button and window that sends a command follows its own command by id and shows the state the core gives it. The HUD keeps no list of
what it waits for and no clock of its own.

In scope (the inventory of senders is `ui.md` section 1, the faults are section 2, cases 10 to 14):
- TargetBar, ModeLetters, ModeBadges, OrderBar, EffectsStrip, SmartPanel, StatsBar, GroupFrames, CharacterSheet: their pending lists and 5 s
  timers go.
- ExamineCapture's prompt count, ExaminePopup's 8 s and InventoryOperations' 17 s go.
- TradeState's limits (6 s, 10 s, 60 s, 360 s), `given_up` and `unclear_buy` of FIX.1331 are an interim and go with them.
- Doors, card verbs, Hit and skill buttons show that a press is under way, and a second press still goes (ADR 0164).
- A closed window: the end of a command that has left comes as a notice and in the Log.
- Buying more than one asks once.

The looks and words are proposed in `ui.md` 3b to 3e; where section 6 there differs, section 6 and ADR 0520 hold.

Out of scope: the core's queue and `MMapper.Command.State` (FEAT.715 step 2), the check for costly commands in the core (step 5).

Fact and owner: the state of a command; owner the core's queue (FEAT.715). The HUD only reads it.

## Acceptance

- No HUD script keeps a list of awaited answers or a timer for them; a contract test forbids it.
- Someone else's rescue, a follower's event or another refused cast never frees a button that waits for its own answer.
- Pressing a mode letter twice while MUME is slow does not undo the first press unseen.
- "Done" counts as success only where the core took the answer by words or state. Unclear is never shown as failed.
- Steps, flee and typed lines are never held by anything shown here.

## Validation

`command_state_smoke` (new): feeds `MMapper.Command.State` for each state and for cases 10 to 14 of `ui.md`, and checks the button, the mark and
the words. `architecture_smoke`: no HUD script keeps a list of awaited answers or a timer for them. `wave4_dialogs_smoke` and `menu_smoke` as
regression. A look by the user at the marks in the game.

## Decisions and evidence

ADR 0520. The looks: decided by the user on 2026-12-30, see "Decision 2026-12-30" below; they replace `ui.md` 3b where the two differ.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build. The core shipped with the client sends `MMapper.Command.State` (`commandState: 1`); checked 2026-12-30.
Blockers / unverified: none.

## Note 2026-12-22

From the C++ session (board cd4435e1a749, 2026-12-22, K4 of FIX.1331): the core's 5 s clock stretches while a pager or a casting spinner runs, the shop's own 6 s (COSTLY_ANSWER_S, trade_state.gd process) does not. After a change of keeper in the same room the old purchase's late 'done' can then show beside the new keeper's Buy (trade_window.gd reset_footer). A misplaced message, no second purchase. Goes away when the window follows its own command's state and keeps no clock, which is this ticket.

## Proposal 2026-12-30, accepted the same day

The user, 2026-12-30: "Lets refine feat 719, including the visuals part - do we want some display on the button itself? Net to it? In the dialog?" Proposed: the button shows only that it waits (dimmed, gold foot line, as HudStyle.pending()), the words stand beside it in the window (ActionReceipt), and on bars without room above the bars, only when refused or unclear. Unclear keeps the line and reads Buy again. Hit, skills and doors: the line only, a second press goes. Mock-up: <storage>/topics/cockpit-looks-1230/index.html. The core sends MMapper.Command.State (spec section 38); no script under src/ reads it yet, so that reader is the first step.

## Decision 2026-12-30

The user, 2026-12-30, on the proposal above and its mock-up: "Looks good. May be add some green check mark, red cross, gray cross and some
uncertainty marker  too?"

Decided: the proposal stands, and each end of a command has a mark before its words.

| End | Mark | Meaning |
|---|---|---|
| Done | green check | MUME did it (only where the core took the answer by words or state) |
| Refused | red cross | MUME said no; its reason in words |
| Not sent | grey cross | the command never left |
| Unclear | gold question mark | sent, no clear answer; the button reads Buy again |

Chosen by the builder and shown in the mock-up, not the user's words: a filled disc where MUME answered and an open ring where it did not, so
the two crosses differ by more than colour; on a bar button without room for words the mark sits on its corner for 3 seconds; Hit, skills and
doors get a mark only when they failed.

A command that is `done` only by `order` was answered, but nobody knows whether it worked: the button comes free without any mark or words.

Still first: a reader of `MMapper.Command.State` in the client (spec section 38), since no script under src/ reads it.

## Independent review 2026-12-30 · 24c04deb1b0f · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- day: 2026-12-30
- sha: 24c04deb1b0f
- verdict: land
- check: command_state_smoke, architecture_smoke
- source: reviews-719/review-3.md in storage
- recorded_by: f50c2f20-4afb-5db1-b857-cac41e9b5c54

## Built 2026-12-30

Commit 24c04deb1b on feat/719-command-marks-1230, which holds feat/770-system-tab-1230. Gate: quick_gate --landing passed, 55 of 55 tests. Every acceptance line is met. One line of the scope is not done as written: ExamineCapture keeps its prompt count, because the core's answer is cut at 32 lines and carries no prompt, and the capture joins longer texts; no button or window waits by it. The account menu and login keep a timer, because the core lists nothing before the game. Small leftovers of the reviews: FIX.2420. Not yet looked at in the game: the foot words, the marks and the greyed Field buttons.
