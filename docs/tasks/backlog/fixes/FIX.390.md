---
id: "FIX.390"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.390 — found_refresh refuses any hand move of the bridge room 118835 ('refused: under')
## Goal and scope

Request: MAPEDIT.167 (the user: the bridge 118837 where it belongs, at its banks) and MAPEDIT.168. Found by batch e4-redhorn.
Rooms: the covered bridge column 118835 / 118836 / 118837, banks 118832 / 118834 (MMapper cells x 362-363, Loseithel).
Finding: any hand move of the deck room 118835 makes `found_refresh` fail its read-back check ("the moves are not read back from the stored form ... (refused: under)"). layout_land.gd place_under_bridges() takes found.json's stored `under` facts only when stored_under_holds() and not hand_bridge_missed(); a moved deck breaks the stored bank fact of 118834, so it sets found_moves.refused = "under" and re-solves, and found_tool.gd moves_check() fails. Trial 1 of batch e4 showed the column move would remove 4 bridge arrows.
Goal: found refresh tolerates a hand-moved bridge deck (re-derives the bank fact from the moved deck instead of refusing).

## Acceptance

- A spec line moving 118835 (or the column 118835-118837 one cell) passes `found_refresh --dry-run`, with the bank fact re-derived.
- Arrow census of the bridge group does not rise (batch e4 trial 1: 4 bridge arrows gone).

## Validation

found_refresh --dry-run on a spec moving the 118835 column (see tools/place_by_hand/ history of batch e4, trial 20261107-231656); hand_edits_hold_smoke.

## Decisions and evidence

See MAPEDIT.167 and the batch e4-redhorn note.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
