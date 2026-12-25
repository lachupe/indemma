---
id: "FEAT.370"
kind: "feature"
status: "done"
priority: "P2"
area: "hud"
renamed_from: []
owner: "unassigned"
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
landed: "24bb7177b000 2026-12-23"
landed_work: "f7f6e15f43fe"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["quick_places_smoke", "quick_buttons_smoke"], "remaining": "QuickStrip and SmartPanel's ranking remain: the place buttons replace SmartPanel in the band form only", "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "landed": "24bb7177b000 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.370 — Client language 5: place actions (room, mob, item) in the quick panel

Area: hud
Depends on: FEAT.366
Owner: unassigned

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md), "Slots and the quick panel". The user, 2026-11-27: "Enter some backway
room where you have to do 'pull lever' to open exit ... or say 'open portcullis', or say 'citizenship' or some
dialogs with mobs. This may be done as actions on rooms or mob or items and managed via the quick panel."

- `#quick -room ID|-mob WORD|-item WORD LABEL=COMMAND` and `#unquick`: entries shown in the quick panel while their
  room is the current one or their mob or item is present; a click runs the command; an entry can be bound.
- Kept in the profile files and in a shared shipped file of place facts (facts about the game, not taste).
- Replaces the ranked fight offers of `SmartPanel`/`QuickStrip` and `data/ui/smart_panel.json`.

## Acceptance

- Entering the room shows its entries, leaving hides them; a present mob or item shows its entries.
- A click runs the entry's command; a binding to the same command shows its key on the entry.

## Validation

A quick panel smoke on a fixed room and fixed room contents; `tools/quick_gate.sh`.

## Decisions and evidence

Depends on FEAT.366 (selection) per Fable, 2026-11-27.

## Handoff / resume

Updated: 2026-11-27 (ticket written; Fable reviewed the drafts against main 398c9f104)
Commit: none
Implemented: nothing yet
Validation: none
Next action: claim after FEAT.366 lands
Blockers / unverified: none

Slice 1 (2026-12-09, branch feat/quick-from-action-370): the session form, for an action. The user, 2026-12-09: "We need
a way to add quick action through #action! (communicate with builtin session)"; which panel: "I mean the quick action
bar. which appears above the slots"; on the limit: "Do we have a sane limit for the amount of quick actions? some
prioritues?". Decided by Fable the same day and built so:
- `#quick [-for SECONDS] [-pri N] LABEL=COMMAND` (the options in either order; N 0 to 9, 5 where none; a label of at most
  24 letters) and `#unquick LABEL`; a bare `#quick` lists them. A click runs COMMAND as a `#button` does. The user's
  example works as written: `#action ^&1 raises $2 hand=#quick -for 30 Group $1=group $1`.
- The bar is the band over the cells, `Hud.selected_row` (the fight line and the door row); the session buttons are its
  third part, `QuickButtons` (src/runtime/hud/quick_buttons.gd), the one owner of the list, the order, the limit and
  the time (fact `hud.quick_buttons`). Not the saved `#button` row (under the cells), not QuickStrip.
- At most six stand; the higher priority first, the newer first among equals; a seventh pushes out the lowest priority,
  the oldest among equals; a newcomer lower than all six is not shown. A narrow band leaves the last undrawn; no wrap.
- Never written to a file; cleared when the link drops and when the character leaves the game (the session's one
  forget). No timer: the node counts the seconds in its own frame, so nothing fires after a clear.
- A `#quick` that puts its button says nothing in the Log (an action may fire it often); a refusal does.
- Guard: tests/quick_buttons_smoke.gd.
- Left of FEAT.370: the saved forms `#quick -room ID|-mob WORD|-item WORD` (refused with a plain line for now), a key
  shown on an entry, the replacement of SmartPanel/QuickStrip, and the guide's separate slide for the example (the
  user: "Mention this as a separate slide. action puts a name on quick panel bar.").

### 2026-12-09 (quick actions from an #action)

The user, 2026-12-09, on the guide slides (relayed by the UX/UI session, verbatim): "We need a way to add quick action
through #action! (communicate with builtin session)".

Decided by Fable, 2026-12-09: the quick row's cells take a session form of `#quick`, usable in any command line and so in an
action's body: `#quick [-for SECONDS] LABEL=COMMAND` puts a button on the quick row, `#unquick LABEL` takes it away; with
`-for` it leaves by itself. Such a button is never written to a file and is cleared when the link drops. Example:
`#action ^&1 raises $2 hand=#quick -for 30 Group $1=group $1`. The saved forms of this ticket (`#quick -room ID ...`,
`-mob`, `-item`) are the same cells, shown while they apply. `#button` stays the saved alias row.

With it, the guide's page `the_action_panel` (data/guide/pages.json, FEAT.585) gets the `#quick` example line; `#button` stays named if it still holds. Settled by the user, 2026-12-09 (relayed by the UX/UI session, verbatim): "I mean the quick action bar. which appears above the slots". `#quick` puts its button on that bar, the one above the slots; the guide calls it "the quick action bar".

The user, 2026-12-09 (verbatim): "Do we have a sane limit for the amount of quick actions? some prioritues?" Decided by
Fable, 2026-12-09: `#quick [-for SECONDS] [-pri N] LABEL=COMMAND`, N 0 to 9, default 5. At most 6 session buttons stand at
once; the game's own buttons of the band (fight line, door row) never leave for them and do not count. Higher priority
first, among equals the newer first. A seventh pushes out the lowest priority, among equals the oldest; a newcomer lower than
all six standing is not shown. On a narrow window the lowest in that order are not drawn; nothing wraps.

Which bar (UX/UI, from docs/current/hud-and-input.md "HUD regions"): the band above the cells, with the fight line and the
door row, not the saved `#button` row under the cells; the builder confirms against Hud.layout().

## Request 2026-12-21 (default keys)

The user, 2026-12-21: "We also need default bindings for the quick actions. I would propose modifier for the actions and keys. I think we have a key for that. The bar should make it clear, which keys that are. a bit" Known: `#quick N` presses only the session buttons (`QuickButtons`), not Flee, Assist, Rescue or the door buttons of the same bar, and no key is shipped for it. Alt with a digit is unbound today. Proposed, not decided: Alt+1 to Alt+6 press the bar's buttons and each button carries its digit. A digit must keep its button while the bar changes, or a press in a fight can send the wrong command.

## Answer 2026-12-21 (default keys)

Asked: "should Alt+1 to Alt+6 press the quick action buttons above the slots, with the number always shown on each button?", with each action keeping its number while the bar changes. The user, 2026-12-21: "on 7 - sounds like a good default, yes". Decided: Alt+1 to Alt+6 ship as `#quick 1` to `#quick 6`; every button of the bar shows its number at all times; an action keeps its number while the bar changes.

## Slice 2 (2026-12-21, default keys)

Built on fix/slot-keys-1221 (ADR 0452): numbers 1 to 6 kept by each button, shown as its current key, Alt+1 to Alt+6 shipped. Guard: tests/quick_buttons_smoke.gd. Flee keeps its own keys and has no number. The saved place actions remain open.

## Note 2026-12-22

The Alt+1 to Alt+6 slice (fix/slot-keys-1221 @ feff8d1d32) was reviewed LAND; it does not close this ticket. Exception to ADR 0483's one second rest, kept on purpose by the UX review session and still to be told to the user: when the rescue button changes from one hurt member to another, its number passes on at once with no rest, because the command is the same (#rescue worst). Buttons with no number: doors, #button, Flee, Save. Low, open: put() with a label and an instead_of that both stand leaves the old button (quick_buttons.gd:134).

## New lead 2026-12-22

Taken over from the session "Client" by the session "UX & UI track: finish and land" (edit machine), at the word of the user. The work is on merge/client-1222 @ cd504c9ae9, not final; 407759b05b is not to be landed. Fresh reviews per ticket run now; the full Godot run follows about 16:00.

## Left undone 2026-12-22

The goal line "Replaces the ranked fight offers of SmartPanel/QuickStrip and data/ui/smart_panel.json" is done for the band form only; QuickStrip and the ranking of SmartPanel remain. Found by the review of merge/client-1222. A button of the same command now takes the old number at once (no rest), also for place buttons from one room into the next: an exception to ADR 0483, to be told to the user.

## Note 2026-12-23

The user looked at the seven Client pictures (New profile form, setup page, aliases list, place buttons, event rules, timers, long Sell button) and was asked whether the Client branch may land with this look once its tests are green. Answer, relayed by the session Wrapping up in the night of 2026-12-22 to 23: "Yes, land it". Pictures: <storage>/client-1222/pictures/1222-2325 and 1222-2110.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: quick_places_smoke, quick_buttons_smoke
- remaining: QuickStrip and SmartPanel's ranking remain: the place buttons replace SmartPanel in the band form only
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
