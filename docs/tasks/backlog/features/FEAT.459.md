---
id: "FEAT.459"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.459 — UI colours and fonts pass: one palette and type scale across HUD, dialogs, launcher and start screen
## Goal and scope

The user, 2026-12-02 ("Colours, fonts, logo? Startup screen?", then on filing: "Do and queue them"): a pass over colours and fonts.

One palette and one type scale for the whole UI: HUD, dialogs, the launcher and the start screen. Today HudStyle holds
the HUD palette and sizes; the launcher and some dialogs set their own. Every colour and size comes from HudStyle (its
one owner); the others call it or are deleted. Fonts: DejaVu Sans Mono for MUME text (FEAT.238); a proportional face for
the UI chrome to choose (free licence, the user's yes).

Fact and owner: new rows in docs/contracts/facts.json by the building branch.

## Acceptance

- No colour or font size outside HudStyle in src/runtime UI code (a contract test, ratchet to 0).
- The launcher, the start screen and the dialogs look of one family in side-by-side pictures.

## Validation

Off-screen pictures of each place it shows; quick_gate. The user looks before it lands as a first visible change.

## Decisions and evidence

- Queued on the Release build session's client/UI track (the user, 2026-12-02: "you keep working on Release topics,
  client stuff and UI").
- Related: ADR 0192 (the name Indemma), ADR 0209 (the logo screen), FEAT.441 (places that still say mume3d), FEAT.238
  (DejaVu Sans Mono shipped).

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: a census of every colour and size set outside HudStyle; pictures of today's screens; two palettes and two UI faces for the user to choose from
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
