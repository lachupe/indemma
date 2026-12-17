---
id: "FEAT.595"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "cb260b1f9361 2026-12-11"
asked_user: "2026-12-16 cb260b1f9361 782824379b065a30 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/offline-wizard"
---

# FEAT.595 — Offline characters and the new-character wizard: Play offline makes and lists offline-only characters (may be nameless), with a config step (import or templates)
## Goal and scope

The user's words (2026-12-11, in order):
> "Or NEW idea: new start - wizard - start off line without chars - create NEW default nameless or default player name char, which is only used for offline - still, get all params and get config import - land in offline UI"
> "Two important ideas: * pure offline chars, which do not cross with the real ones, may be nameless. * importing or selecting which templates to pick for the new chars new config is important"
> "Can we actually get my proposal done?"

Goal 3 (release track: start screens). Decisions: ADR 0333. Paths: src/runtime/profile/profile_store.gd,
src/runtime/hud/profile_screen.gd, src/runtime/hud/offline_screen.gd, src/runtime/app/start_controller.gd,
src/runtime/hud/config_tree.gd.

Fact and owner: new: profile.offline_kind, owner src/runtime/profile/profile_store.gd:offline_only

## Acceptance

- Play offline with no offline character opens the wizard; name optional; nameless shows as "Nameless".
- Offline characters are never in the MUME list, never found by a MUME login, and keep their own config file (offline-N).
- The config step: Templates (class file, keys layout, part ticks) or Import from (a MUME profile or an offline character).
- Made, the character is played in the offline UI; MUME characters stay playable offline behind "MUME characters…".

## Validation

tests/offline_wizard_smoke.gd, tests/offline_kind_contract_smoke.gd; quick_gate.

## Decisions and evidence

ADR 0333 (worker's calls marked there: MUME characters offline kept as a separate list; palette and layout stay client-wide).
Design: the UI atlas's PROPOSAL flow (storage ui-atlas, round 2).

## Handoff / resume

Updated: 2026-12-11
Implemented: offline kind in ProfileStore, wizard mode of ProfileScreen, offline window lists, templates step.
Next action: the user's look at the wizard.
Blockers / unverified: no picture taken; palette not part of the wizard (client-wide).
