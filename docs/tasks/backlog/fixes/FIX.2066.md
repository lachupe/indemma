---
id: "FIX.2066"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["75d0677a9447930c73b9113955fe8018"]
---

# FIX.2066 — Moves do not update: your own bar and the group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "moves of me and khadir do not seem to be updating. Not on my screen"
Outcome: the moves bars follow the game, for the player and for group members.

## Acceptance

- A change of moves the game sends is shown at once on the player's bar and on the member's card.
- What the game does not send by itself is named here with its source.

## Validation

A smoke that feeds the packages and checks both bars.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/75d0677a9447930c73b9113955fe8018.webp`. After walking, `stat` in the Transcript said 39/39 hits, 79/79 mana and 101/129 moves; the user told the group that the moves did not update.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
