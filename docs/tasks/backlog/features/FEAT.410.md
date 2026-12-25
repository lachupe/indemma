---
id: "FEAT.410"
kind: "feature"
status: "done"
priority: "P2"
area: "hud/input"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.410 — Create a ticket without the command line: a HUD button, and F11 in aza opens a ticket prompt
## Goal and scope

The user, 2026-11-29: "Add a button to file a create ticket request, for me maybe even a keybind, like F11. It is
annoying to go into text mode and out. For F11, open a text input the same or similar a gtell one - maybe just a little
bit bigger, but not covering much of the screen."

The prompt exists: the shipped core's gtell key is `#bind G=#prompt gtell: tell group $0` (bindings.txt:141).

1. In the user's include file `data/profiles/include/aza.txt`: `#bind F11=#prompt ticket: #createticket $0`. It
   replaces slot 11 for the user only. Check that the F-key rule (InputBindings NOT_ON_FUNCTION_KEYS) accepts it,
   and say so in the keys window's source column (include:aza).
2. A HUD button for everyone: a small "ticket" icon among the system buttons. It opens the same prompt.
   `#createticket` stays in the Project group. The button follows the style guide (24 px target, palette tokens, no
   tooltip in play).
3. The prompt for a ticket is wider than the gtell one, for a sentence or two, and still one line and short. It
   stands where the gtell prompt stands and covers no more of the screen.
4. Enter files the ticket through `#createticket` (picture question as today). Escape cancels.

## Acceptance

- F11 in play, for the user, opens the ticket prompt. Typing and Enter files a ticket for the room viewed, with no
  command line focus.
- The button does the same for any player.

## Validation

The prompt/binding smokes, an off-screen picture of the open prompt, quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Refresh 2026-12-22

Built, though the handoff is an empty template: the prompt on F11 (7f59b850b8, 2026-12-06) and the button in the top bar (FEAT.463, done). ADR 0452 (2026-12-21) takes F11 out of the shipped keys; FIX.1397 (default keys) carries that, so check the key against it. Left: the wider prompt of item 3, if it is still wanted after that.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
