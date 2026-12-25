---
id: "FIX.1470"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Relief panels west of 33 and north of 5616 show no speckle"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "texture_imports.py check that murals have mipmaps"
deep_check: "Pictures of 33 and 5616 after the pack lands"
landed: "ea09d152e90c 2026-12-25"
landed_work: "e43032b3dde1"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "1c9c0a5b-a3d6-5222-8cf4-0f91579be282", "House kit"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "sonnet", "day": "2026-12-25", "sha": "e43032b3dd", "verdict": "land", "check": ["test_texture_imports.py"], "source": "storage/topics/sheet-speckle-1467/review-1470-landed.md", "landed": "ea09d152e90c 2026-12-25", "topic": {}, "recorded_by": "1c9c0a5b-a3d6-5222-8cf4-0f91579be282"}
closed: "2026-12-25"
---

# FIX.1470 — Relief wall panels show black-and-white speckle: the hall wall west of 33 and the north wall of 5616
## Goal and scope

Request: Title of the ticket; cause found 2026-12-24 in storage/topics/sheet-speckle-1467/cause.md.
Outcome: The relief wall panels (the hall wall west of 33, the north wall of 5616) stop showing black-and-white speckle: the wall pictures are imported with mipmaps (286 of 288 had none; tools/texture_imports.py LOSSY). No bake. Not in this ticket: the turf hill lids and white line of FIX.1467.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From a distance the hall wall west of 33 and the north wall of 5616 show no black-and-white speckle.
- After the pack has landed, on another checkout a mural's .ctex has grown (mipmaps present).

## Validation

tools/texture_imports.py fix; the murals pack and data/store.json land together (branch fix/mural-mipmaps-1470-1224 per its notes); tests: not named, not decided. Look at 33 and 5616 afterwards.

Capture rooms: 33, 5616

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
Held for Graphics by a note of 2026-12-24 (order: after FIX.1538 and FIX.1632); the order of 2026-12-24 puts it to House kit: check the board before starting. Review verdict: LAND AFTER the murals pack; after bake 24ae8bfcad1d lands: merge main, tools/store.sh pull, texture_imports.py fix, push the pack again, gate.

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-24

Belongs to Graphics (the user's split of tickets by session, relayed by Bugfixing 2026-12-24, board 1da5c83f9626). Order: after FIX.1538 and FIX.1632.

## Note 2026-12-24

Cause found by reading, 2026-12-24: storage/topics/sheet-speckle-1467/cause.md. FIX.1470: wall pictures imported without mipmaps (286 of 288) though drawn with a mipmap filter; tools/texture_imports.py LOSSY. FIX.1467 sheet: turf hill lids outside build_hillside have a flat colour with no picture; use Smial.turf_material. The white line of FIX.1467 is not settled. No bake for either.

## Note 2026-12-24

Review: LAND AFTER the murals pack. Branch fix/mural-mipmaps-1470-1224 @ 6932954db8. Pack and data/store.json must land together; push from a checkout with the full mural set; afterwards check on another checkout that a mural's .ctex grew.

## Note 2026-12-24

Branch fix/mural-mipmaps-1470-1224 @ ea09d152e9 has the pack with mipmaps. Bake (24ae8bfcad1d, 2026-12-24) pushed another murals pack for tonight's bake (two east-temple-floor import files). After that bake has landed: merge main, tools/store.sh pull, texture_imports.py fix, push the pack again, then the landing gate.

## Note 2026-12-25

fix/mural-mipmaps-1470-1224@c17dd48e95: main merged, murals pack rebuilt on the east temple's and pushed (store 46506dd1); waits for packs, then gate

## Independent review 2026-12-24 · 6932954db8 · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-24
- sha: 6932954db8
- verdict: land
- check: test_texture_imports.py
- source: FIX.1470 note 2026-12-24: LAND AFTER the murals pack; the pack is now on the branch
- recorded_by: 1c9c0a5b-a3d6-5222-8cf4-0f91579be282

## Independent review 2026-12-24 · 6932954db8 · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- model: unknown
- day: 2026-12-24
- sha: 6932954db8
- verdict: land
- check: test_texture_imports.py
- source: FIX.1470 note 2026-12-24: LAND AFTER the murals pack; the pack is now on the branch
- recorded_by: 1c9c0a5b-a3d6-5222-8cf4-0f91579be282

## Note 2026-12-25, after landing

Pictured on main @ 2b2f4c53c2 at noon (storage/rented/results/main-1225-024656-2892397/pics): 5616 north, the relief panel reads as carved
stone with no speckle. The view of 33 shows no relief panel: by storage/topics/sheet-speckle-1467/cause.md the panel named "west of 33" is on the
north wall of room 31 (king-relief). A picture of 31 north is ordered. Still missing to close: that picture, and a review of c17dd48e95.

## Note 2026-12-25, room 31

31 north pictured near and from size 60 on main (storage/rented/results/main-1225-031637-3200969/pics): the king relief is clean stone, no
speckle at either distance. Both pictures of the acceptance are done. Missing to close: a review of c17dd48e95 (the .import files and the pack).

## Independent review 2026-12-25 · e43032b3dd · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: sonnet
- day: 2026-12-25
- sha: e43032b3dd
- verdict: land
- check: test_texture_imports.py
- source: storage/topics/sheet-speckle-1467/review-1470-landed.md
- recorded_by: 1c9c0a5b-a3d6-5222-8cf4-0f91579be282
