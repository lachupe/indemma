---
id: "FEAT.619"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "91001b94b674 2026-12-15"
asked_user: "2026-12-16 91001b94b674 496932ba334cdc50 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/player-defaults"
---

# FEAT.619 — Ship neutral starter aliases and bindings, keep personal files importable and let players rebind fixed inputs
## Goal and scope

The user's words are recorded in ADR 0359. Personal rules go in ordinary import files outside the release.
Keep new player aliases and controls useful without relying on one person's habits.

## Acceptance

- A new character gets the system controls without template key overrides or unsolicited actions.
- A player can import shared and character definitions, including buttons, then reload them.
- The bindings editor lists command line shortcuts and camera gestures. Rebinding and resetting work in play.

## Validation

The config_include, client_bindings, input_layer, menu, keymap_overlay, char_copy_reset, map_doors and client_manual
smokes cover the defaults, editing and import. A separate offline import of the personal files read back all 425 core,
33 mage and 9 warrior definitions. No live session.

## Decisions and evidence

ADR 0359 refines the starter content of FEAT.577 and the input rules of ADR 0148. ConfigTree.laid owns
client.config_layers. KeyPresses.press and InputBindings resolve input.binding. The release reads no personal files.

## Handoff / resume

Updated 2026-12-14 CET. Implemented the split and editable controls. Awaiting a player look after landing.
