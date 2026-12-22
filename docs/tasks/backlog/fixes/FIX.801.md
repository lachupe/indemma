---
id: "FIX.801"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.801 — #ungag and switching a gag off cannot reach the shipped or include-file gags #gag lists
## Goal and scope

Found by the Release build session's audit of the client language (2026-12-02, the Coordinator's client track). `#gag` lists
the Gags of every layer (effective_actions(): the shipped ones, the include files', Core's, the Character's), but `#ungag
N|LABEL` looked only in Character and Core, and the switches (`#action +/-label`, the Log settings' Gag ticks:
set_action_on()) also in the include files but never in the shipped layers. So `#ungag` of an include file's Gag answered
"no Gag X" for a Gag #gag had just listed, and a shipped Gag could not be switched off at all. Owned:
src/runtime/hud/command_engine.gd (_locate(), _unaction(), set_action_on(), `#action >label`).

## Acceptance

- One lookup (CommandEngine._locate()) for #ungag, the switches and `#action >label`; _find_action() and
  _included_action() are gone.
- `#ungag` of a read-only Gag (an include file's, a shipped one) switches it off in the profile above it and says so;
  `#ungag` of that copy removes it and says the read-only one applies again.
- `#ungag N` reaches the N-th Gag `#gag` lists, whatever layer holds it.

## Validation

config_include_smoke (read_only_gags()); command_engine_smoke, gag_editor_smoke, log_settings_smoke, gag_engine_smoke,
highlight_smoke; quick gate.

## Decisions and evidence

- Read-only layers stay read only: a change is a copy in the profile above (FEAT.394's rule for include files, now also
  for the shipped layers), never an edit of the file.
- Folded in (the Coordinator's word): LineRuleList.remove_rule() keeps the file's last newline.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: branch fix/ungag-layers
Implemented: _locate() as above; _read_only_holder() for the "applies again" line; remove_rule()'s newline
Validation: see the hand-over
Next action: land
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (823bf43d46 2026-12-02 FIX.801: #ungag and the Gag switches reach every Gag #gag lists, throu); not re-verified by picture.
