---
id: "FEAT.401"
kind: "feature"
status: "done"
priority: "P3"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.401 — Rules leftovers from 9.7: a variable shown on a button, deleting an alias lists what uses it
## Goal and scope

What is left of 9.7's MVP (aliases, variables and key bindings) after FEAT.365, 366, 368, 369, 394 and 400:

- **A variable shown on a button.** A button or bar cell can show a variable's current value, for example the
  container or `$door`. A missing value shows visibly empty. It updates when an alias sets the variable.
- **Deleting an alias lists what uses it.** Removing or renaming an alias that a button, bar cell or binding calls
  lists those first, instead of leaving them silently broken.
- **A hand check on a real keyboard:** NumLock, Alt chords the OS grabs, capture in the keys window, save and
  reload. 9.7 left this unverified.

## Acceptance

- `#button -show door Door=open $door` (or similar syntax) shows the value of `$door` on the button.
- Deleting an alias used by a button names the button in a notice and in the keys window.

## Validation

alias_buttons_smoke, the keys window smokes, quick_gate. No bake.

## Decisions and evidence

- Split out of 9.7 on 2026-11-28 when 9.7 was closed as covered.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
