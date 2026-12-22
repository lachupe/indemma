---
id: "FIX.698"
kind: "fix"
status: "done"
priority: "P2"
area: "hud"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.698 — A received tell shows twice: near the avatar and above the action bar; keep only the lower one
## Goal and scope

The user, 2026-11-29: "The tells land in two separate places, above, near the avatar (since when?) And down below the
character near action bar. Leave only the lower one."

The lower one is FloatingMessages (hud.gd:201, "important messages float over the world above the action block"), fed
by MUME's `tell` XML element. Find the upper one near the player frame:
- a `#show notice` from an action;
- the planted tells action of FIX.697 (it went to comms; removed from the user's files);
- group calls;
- another HUD path.

Remove it at its source, and record when it came in (git log).

## Acceptance

- A received tell shows once, above the action bar; the Comms tab still lists it.

## Validation

A smoke feeding one tell element, counting where it shows; quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above): keep only the lower one.

## Handoff / resume

Updated: 2026-11-29 (Europe/Riga)
Commit: fix/ui-small-1129
Implemented: the upper one was the starter Highlight `* tells you * => green bold notice` (FEAT.43, HighlightStarter):
a level-3 notice says the line beside the player's frame (HighlightNotice), while FloatingMessages floats every tell
above the action bar. The starter's tell rule is `green bold pulse` now (it still glows in the Log); RulesMigration
rewrites that exact starter line once in an existing highlights.txt (marker rules-migrated-fix698), a line the player
changed is left alone.
Validation: highlight_smoke (a tell is level 2; the migration once, the rest kept), selection_target_smoke,
config_include_smoke, client_actions_smoke; quick_gate.
Next action: none
Blockers / unverified: none
