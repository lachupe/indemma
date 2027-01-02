---
id: "FEAT.863"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.863 — Elven landmarks from outside: the Mindon, Elostirion, the Black Stone Tower and the hollow tree 17697 look like their words
## Goal and scope

Request: split off FEAT.861 on 2026-12-28 (Codex House kit gave the exteriors to the House kit worker). The user to Codex: "Have workers go through all the remaining elven places and adapt them to the new kit."
Outcome, as proposed (not decided by the user yet):

| Place | Words | Drawn today (mouth_seats, house_census) | Proposal |
|---|---|---|---|
| Mindon 1835, from 1838 | "Tallest and most high of the towers", "The colour of untrodden snow", "Large arched windows surround the lower level" | ks2_tower_small_elven, 10 m, moss at its foot, smaller than the hall beside it | a tall snow-white tower with arched windows round its foot |
| Elostirion 1494, from 1191 | "a high, white tower completely made of stone. It rises several hundred feet toward the sky" | the same 10 m model | the same family, taller and plainer |
| Black Stone Tower 119775, from 119773 | "black stone", "white mortar", door frame of "white-speckled stone"; "camouflaged by the forest" | the same white model, 4.65 m wide | a dark, worn, ivy-grown tower, still easy to miss |
| Wooden Foyer 17697, from 2016 | "this gigantic tree is still alive, the centre was hollowed long ago" | Tudor_Cottage | a great living tree, its root door hidden |
| Lighthouses 1648, 1733 | elven, upright, solid stone | Elven_Lighthouse, from the picture the user approved | leave |

Depends on: the user's word on the look.
Constraints: hidden doors stay hidden; MAPEDIT.271, the user at 17697: "this is a legendhome and should also be lined up according to exits"; reuse models before making new ones; no paid generation without the user.

## Acceptance

- Seen from the room outside, each of the four shows what its words say.
- No hidden door is given away, and the lighthouses do not change.

## Validation

Capture rooms: 1838, 1191, 119773, 2016

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-28

Proposal built on feat/elven-landmarks-863-1228 @ d22ef8f636, NOT to land before the user has seen pictures. CPU previews: storage/topics/house-kit-1228/elven-previews; notes ELVEN.md there. Game pictures queued 2026-12-28.

## Study to use, 2027-01-02

See indemma-knowledge studies/site-atlas-2027-01-01 (towers and landmarks with plates and close readings; noted in full on FEAT.652).
