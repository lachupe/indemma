---
id: "FEAT.244"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.244 — Elven defiled set and the Amon Lanc halls in ruined and defiled elven pieces, greyed
## Goal and scope

The user, 2026-11-12 (decision 7): yes, the ruined and defiled elven pieces, greyed, for the spoiled halls under Amon Lanc (Dol Guldur). The elven kit is Noldorin stone and was kept away from Silvan places on purpose; here the rooms themselves say limestone halls, smooth grey slabs and carved stone arches, so they wear the ruined and defiled elven pieces in a grey tint instead of waiting for a Silvan kit.

Two parts: (a) the elven defiled set, for rooms the readings call defiled (8) and about 15 with the hand list: three walls (runes hacked out and scrawled over; the Eye daubed; green sludge from a crack) and a statue with an iron eye for a head (model request row 4); (b) a hand list of the Amon Lanc rooms and a grey tint: the Silvan halls 113949, 114185 to 114190 (7; "Faint remains of elven runes ... viciously scrawled out", 114187 Crumbling Hall), the mural passages 116189 to 116210 and 115344 (7), 104893 Hall of Murals; they now wear plain dungeon, orcish hewn or cut rock. Their pieces are the ruined set of the elven ruins job (FEAT.241) plus the defiled set.

The Dark Grove (115593 to 115596, trees) and Dol Guldur's own natural basalt rooms stay as they are; the dark corrupted mallorn is parked. By the user's rule an explicit hand list is the means, no broad rule. Existing pieces that can fill: the statue fit in `statue-elf-states`, `mossy_wall_fragment_*`, `urgent_rubble_heap_dressed`.

## Acceptance

- The listed Amon Lanc rooms show ruined and defiled elven walls in a grey tint, not plain dungeon, hewn or cut rock.
- Defiled elven rooms by the reading (8) show the defiled walls; whole and ruined rooms elsewhere are unaffected.
- The hand list is a data file with the room ids and a reason per line; nothing is inferred beyond it.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule test: the hand list's rooms get the pieces and tint. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 15, decision 7.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: needs the elven ruined pieces of FEAT.241 (which depends on feat/builder-kits landing); defiled models (row 4) from Model generation

## Dependency taken from this record's own text, needs its elven ruined pieces (2026-12-25)

Depends on: FEAT.241

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
