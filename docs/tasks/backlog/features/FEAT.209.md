---
id: "FEAT.209"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.209 — Portal-only model scale for a space's gate without restating the space (East Gate of Moria 80%: MAPEDIT.325)
## Goal and scope

Request: MAPEDIT.325 (the user, 2026-11-04: "scale the gate down to 80% of current. Keep the stair, keep the ground"). Found by batch e4-redhorn.
Rooms: 16350 / 16435 / 17903, space:moria (1083-room hand entry), its portal at the East Gate.
Finding: the gate model's size is a field of space:moria's portal (sized 11 -> 8.8, sink 0.71 -> 0.57, sized_front 0.58 -> 0.725 for 80%). A spec restates a whole space, keeping only rooms/name fields, so a --force restatement of space:moria to change one portal size is too fragile. Wanted: a portal-only model scale field a spec can state without restating the space.

## Acceptance

- A spec states a portal's model scale (80%) alone; space:moria's other fields and its 1083 rooms stay as the layer has them.
- Stair and ground unchanged.

## Validation

place_by_hand check --drift shows only the scale; great_gates_smoke; capture of 16350 / 17903.

## Decisions and evidence

See MAPEDIT.325 and the batch e4-redhorn note.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
