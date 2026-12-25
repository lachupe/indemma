---
id: "FEAT.241"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.241 — Elven ruined kit: cracked walls and the ruined house wall for Ost-in-Edhil's House of the Mirdain and Celebrimbor's palace
## Goal and scope

The user, 2026-11-12 (decision 3): the ruins first, then the living-town panels. The elven kit is one carved panel and a house wall; ruined, abandoned and neglected elven rooms (about 96 walled) stand whole or wear the mine's cut rock.

One job: (a) the elven ruined look as state rows of the kit: carved wall cracked and part fallen, half wall, cracked arch (split keystone), broken corner, pillar stump; and the ruined house wall with an empty window, for roofed halls; (b) fix by data why the House of the Mírdain's halls (rooms 13334 to 13373, about 30; read "elven Noldor, stated", words "neglected", "ruined") wear cut rock: read their masonry and wall words, correct the data so they go to the elven kit.

First places: Celebrimbor's palace 13398 to 13412 and 15000 to 15006 (21 rooms, whole elven house with windows today; "pillaged", "destroyed by heavy hammer", roofed so a state of the house wall) and the House of the Mírdain. Then Tower Hills 113019 to 113031, Swanfleet 12085 to 12089. Ost-in-Edhil's outdoor wall and breach (13264, 13314) stay with the ruin builder, not this kit.

Models: model request rows 2 (six pieces) and 3 (ruined house wall and empty window); Tripo with Meshy fallback; Model generation owns them. Reuse of existing ruin pieces (`single_pillar_pale_broken`, `amon-sul-fallen-blocks`) is looked at first.

Depends on `feat/builder-kits` landing (the culture-kit rule and the state rows live there); do not start the rule part before it has.

## Acceptance

- The ruined, abandoned and neglected states of walled elven rooms pick the ruined pieces; whole and long-forgotten rooms keep the whole kit.
- Celebrimbor's palace shows empty window openings and cracked walls, not whole walls with windows.
- The House of the Mírdain halls wear the elven kit (ruined state), not cut rock; the cause is recorded under Decisions.
- The living-town panels (study model row 5: tall blind arch, planted niche, plain; 222 rooms in Grey Havens, Rivendell, Valinor) are not part of this job; they come after the ruins look is accepted.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule tests: state to piece, and the Mírdain rooms' kit choice. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order. Row 2's elven pillar stump as a retexture of `urgent-column-stump-ruin` is such a row.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 3, 4 (merged), decision 3 (ruins first).

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: depends on feat/builder-kits landing; ruined models (rows 2, 3) from Model generation

## The user, 2026-12-25

"Add ost-in-edhil to the list": the whole ruined city goes on House kit's list (FEAT.633) among the cities, before the Blue Mountains. This ticket's ruined elven walls are its first part.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
