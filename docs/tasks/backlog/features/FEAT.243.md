---
id: "FEAT.243"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.243 — Dark orc camp set: black tent, hides on poles, crooked stake wall and gate, skull poles, log benches
## Goal and scope

The user, 2026-11-12 (decision 5): yes, the dark camp set. 65 orc camps and 97 orc-built rooms outdoors (southern Mirkwood 30, Old Forest Road 12, Emyn-nu-Fuin 3, Redhorn Pass 3, Road to Fornost 3) use the pale village palisade and a stock tent. The words ask for: a black tent ("A black tent has been hastily", 101283), hides on poles ("hides strung between poles"), a dark crooked stake wall with a banded gate (112256 Orkish Outpost), skull poles (10 items, 114382 Inside the Camp), log benches, the warg kennel fence (112020).

The camp set, pieces from model request rows 20 to 24: black hide tent, hide shelter on poles, dark palisade run and banded gate, skull pole, log bench, warg pen fence; the existing outpost pieces stay; canvas and timber looks are tinted dark in orc camps (a dark tint for camp looks). Reuse first: `made_hut_lean_to` is a ready shelter (0 credits); `outpost_banner_skull`, `outpost_palisade_platform`, `orc_skull_arch`, `orc_banner` exist and were never drawn; the other fits are retexture-only.

Rooms and first looks: 101283, 118491, 118496, 114382, 101861 (tents); 112256, 111597, 111338, 112240, 115505, 9196 (palisades); 112238, 114357 (benches); 112020 (kennels). Rules: camp rooms pick the set by place kind and orc builder; the things named under structures and decoration (palisades 48, tents) must reach the prop step (study ticket 10, not filed; this job does what camps need).

Depends on `feat/builder-kits` landing: the 313 orc-built rooms that do not wear the orc kit are a finding for the kit rule's owner and are not changed here.

## Acceptance

- An orc camp outdoors shows a black or dark-tinted tent, hide shelters, a dark crooked stake wall with a banded gate where the words ask, and skull poles at 114382.
- The pale village palisade is no longer used in orc camps; other peoples' palisades are unchanged.
- Pieces already in the repo are used before new models are ordered.

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule tests: camp kind to piece. Captures of 114382, 112256, 101283 off-screen on the desktop. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order. The dark-retextured palisade and tent rows (21, 20) are such retexture rows.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 11 (14 not merged: parked), decision 5.

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: depends on feat/builder-kits landing; models from Model generation (rows 20 to 24)

Model request: `module:orc-palisade-crooked-banded-gate` (P2), `prop:log-bench-rough` (P3), `module:warg-pen-fence` (P3); the skull pole, black tent and lean-to shelter already exist in docs/model-requests.md (2026-11-15)

## Refresh 2026-12-22

"When unblocked" no longer means feat/builder-kits: that branch of November is gone, and city houses follow ADR 0384 (roofed models and shared pieces). The models of rows 20 to 24 are still needed.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
