---
id: "FEAT.166"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.166 — Containers the words name (chests, sarcophagi, coffers): drawn once where the description places them, actionable from the room's contents
## Goal and scope

The user, 2026-10-31, at Burial Chamber 798 (MAPEDIT.193): "where is the sarcophagus? It is mentioned in the description. It's an important piece of room and usually also lootable. Add a ticket to make sure chests, sarcophagus and things like that - they might also pop up twice. Once in description, once as content of the room. Description provides more information about the placement, so it should be placed. content should provide information that it is actionable - examine, open, get all sarcophagus etc".

Map-wide: a container named by a room's description (chest, sarcophagus, coffer, casket, tomb, crate...) is drawn once, placed where the words put it. When the same thing is also a listed object of the room's contents, the drawn prop and the content item are one thing: one model, and the content's actions (examine, open, get all) apply to it.

## Acceptance

- Every room whose description names a container shows one model of it, at the place the words give (by a wall, in the middle, on a dais).
- A container both described and listed in contents is drawn once, not twice; clicking it offers the content's actions.
- Burial Chamber 798 shows its sarcophagus.

## Validation

Not started; filed from the 2026-10-31 mapedit batch.

## Decisions and evidence

Related: FEAT.24 (ground items and the looting dialog), FEAT.61 (Blue Mountains props), FEAT.17 (murals). Source: MAPEDIT.193.

## Handoff / resume

Updated: 2026-10-31
Commit: none
Implemented: nothing yet
Validation: none
Next action: design
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
