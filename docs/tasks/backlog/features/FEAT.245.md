---
id: "FEAT.245"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.245 — Men by region: tint per region, wattle-and-daub and log wall looks, no new stone kit
## Goal and scope

The user, 2026-11-12 (decision 8): Men by tint plus two more wall looks; no new stone kit. After `feat/builder-kits` every people of Men wears Bree's fieldstone. One job in three parts:

1. A tint per region and kit (small change in the look table, then data): Angmar's stone of Men near black (78 walled rooms; "dark stone", "black stone"), Tharbad's ashlar pale and worn against Fornost's grey (Men of Tharbad 158 walled), Moria's dwarven stone cold and dark, the Blue Mountains' warmer. The orcish kit already carries a tint per kit; this is per region.
2. A wattle-and-daub wall look for Dunland and the hill-men (Dunlendings in Dunland and Eregion 78 rooms: "clay daubed on a wooden frame"), built in code like timber and earth today or as a small kit of three pieces; hide eaves come with FEAT.240.
3. A log wall look for the Beornings and Woodmen (Men of the Anduin vale 82 rooms: "timber, logs, thatch on log rafters"); thatch eaves with FEAT.240.

The modeller decides code-built or three-piece kits after one trial; model request: `module:` rows for wattle and logs, filed with Model generation if needed. A state tint (worn, forgotten, neglected: 2,415, 818 and 2,443 rooms) is not decided by the user and is not part of this job.

Rooms: Tharbad, Angmar, Dunland, Ettenmoors and Fornost hill-men (50), the Anduin vale. The Rohirrim earth look stays as it is. No new stone kit.

## Acceptance

- Angmar's Men's walls read near black, Tharbad's pale and worn, beside Bree's fieldstone; Moria and the Blue Mountains differ in tint.
- Dunland rooms where the words say daub show the wattle-and-daub look; Beorning and Woodmen rooms where the words say logs show the log look.
- No new stone kit is added; unchanged regions keep today's look.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule tests: region to tint, words to wall look. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 12, 16 (merged), decision 8.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
