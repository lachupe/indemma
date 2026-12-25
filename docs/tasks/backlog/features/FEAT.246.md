---
id: "FEAT.246"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.246 — Five fountains by the words: grey stone town, white carved, small wall, bone of Carn Dum, Shimmering Fountain of Caras Galadhon
## Goal and scope

The user, 2026-11-12 (decision 9): yes, all five fountains. One toy basin serves all 125 fountains; 61 are flagged as stand-ins. Three stock fountains chosen by the words, and two unique ones:

- grey stone town fountain (model row 12; about 35 rooms: 117078, 117639, 3769, 17219, 1756, 74, 102618; "large grey stone fountain"),
- white carved elven or Arnor fountain (row 13; about 30: 3894, 110605, 22009, 108508, 102627; "well-crafted white fountain", "richly adorned white marble fountain"),
- small wall fountain (row 14, about 15 rooms, "small white fountain") plus a crumbling state (5 rooms, "crumbling fountain"),
- the bone fountain of Carn Dûm (row 15; 103000 Fountain Court: "fountain built of human bone, oozing a liquid from eye sockets"),
- the Shimmering Fountain of Caras Galadhon (row 15; 22010: "white marble fountain" before the great mallorn).

Rule: choose the look by the room words (grey stone, white, small, crumbling), the two unique ones by room id from an explicit list. The prop step keeps the fountain's provenance (why it is in the room, per the project rule). Reuse: `single_fountain_lion_head` (a wall fountain, never drawn) can serve the small wall type; no free-standing fountain model exists, so the grey and white fountains are new (Tripo).
Models are made by Model generation (rows 12 to 15); the rule can land with stand-ins marked.

## Acceptance

- Rooms whose words name a grey stone, white, small or crumbling fountain draw that look instead of the toy basin; 103000 and 22010 draw their unique fountains.
- Rooms that name a fountain with no look word keep a stock look by people (grey stone town, white elven or Arnor), never the toy basin.
- Stand-in flags drop for the rooms now matched.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule test: words to fountain look, the two unique ids. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order. Row 14's white retexture of the lion-head fountain is such a row.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 8, decision 9.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: fountain models (rows 12 to 15) from Model generation

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
