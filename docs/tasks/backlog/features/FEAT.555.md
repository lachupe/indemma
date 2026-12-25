---
id: "FEAT.555"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.555 — Far notes: do not draw a distant city marker (Grey Havens) when the camera is close to the character
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request (2026-12-06, request e808c194d840448f0bad70ecff1c2daa, room Wet Meadow 105388)

"I guess no need to show grey haven in this exact case? I mean close up to a character (distance camera to char) and showing very far notes". Picture keep/finds/request-pictures/e808c194d840448f0bad70ecff1c2daa.webp. Belongs to the far-view and zone-model-list topic (Blue Mountains draw-cost, PERF.20/16/13/22/23); no action until that topics proof of concept.

## Request (2026-12-06, request e808c194d840448f0bad70ecff1c2daa, room Wet Meadow 105388)

"I guess no need to show grey haven in this exact case? I mean close up to a character (distance camera to char) and showing very far notes". Picture keep/finds/request-pictures/e808c194d840448f0bad70ecff1c2daa.webp. Belongs to the far-view and zone-model-list topic (Blue Mountains draw-cost, PERF.20/16/13/22/23); no action until that topic's proof of concept.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
