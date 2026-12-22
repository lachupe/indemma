---
id: "FIX.742"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.742 — action_rules_smoke red on main: the mood buttons have no action rule
## Goal and scope

Found by the UI fixes session (2026-11-30) and filed at the Laptop Coordinator's request: tests/action_rules_smoke.gd
fails on main (9f1249148): "every action the buttons ask about has a rule or is always available on purpose; without:
mood.aggressive, mood.wimpy".

Cause: FEAT.409 and FEAT.413 (194a88670, 11-29 20:01: "mood list on one click, #change for every mode, fight-band
Aggressive/Wimpy") gave TargetBar.COMMANDS the actions `mood.aggressive` and `mood.wimpy` (`#change mood aggressive`,
`#change mood wimpy`), but data/ui/action_rules.json has neither a rule for them nor an `always` entry with the reason
they are always available. First main commit with it: afa4acfd2 (11-29 23:18, the first-parent main commit that
contains 194a88670). Not the UI fixes track's change; owned by whoever owns FEAT.409/FEAT.413 (the fight band).

Owned: data/ui/action_rules.json.

## Acceptance

- action_rules_smoke passes: the mood actions have rules (MUME's, if `change mood` is refused in some position) or an
  `always` entry naming why they are always available.

## Validation

action_rules_smoke; quick_gate.

## Decisions and evidence

Likely one line, an `always` entry such as "mood.*": "the character's mood setting (#change mood); no rule of MUME's
is tabled for it". Whether MUME refuses `change mood` in any position (asleep, stunned) is the owner's call; not
guessed here.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: landed as 46a4f8a54
Implemented: data/ui/action_rules.json: always entries for mood.aggressive and mood.wimpy (MUME's mood is a setting, not tied to position)
Validation: action_rules_smoke; quick_gate (passed)
Next action: none
Blockers / unverified: none
