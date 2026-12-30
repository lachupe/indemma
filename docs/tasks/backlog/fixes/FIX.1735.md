---
id: "FIX.1735"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"visual": "17501, 60808, 119695 and 119696 stand on their faces as their words say"}
topic_plan: "self"
fast_check: "a test of the four rooms' floors over the land, red first"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/hidden-and-clefts-bake-1230"
worktree: "mume3d-bf-2143"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/hidden-and-clefts-bake-1230", "started": "2026-12-30T11:16:39Z"}
---

# FIX.1735 — The mouth of the ventilation shaft (17501 south) is drawn on the ground, the words place it up the cliff
## Goal and scope

Request: the user, 2026-12-30: "1" (rebuild all four as the text says, next bake; asked in the Bugfixing chat).
Outcome: each of the four rooms stands where its own words put it, on a face, with the way down over its edge.
- 17501: "The ventilation shaft ends in a cave, facing north. The caveentrance is located approximately seven yards up a sheer cliff face."
- 60808: "a narrow cleft high upon the western side of the mountain ... coated in ice ... pushing you down the western side some five meters"
- 119695 and 119696: "a narrow cleft high upon the northern side of the mountain ... coated in ice", down some five and some eight meters.
Depends on: none
Constraints: exits decide passage, readings only the look; one rule for a room whose words put it up a face, not four room lines, unless the study shows the hand layer is the right owner; ADR 0457 and the bake rules page stay true.

Fact and owner: to be named by the fix (`tools/facts.py who`), the room's floor over the land below it.

## Acceptance

- 17501 is a small cave open to the north; the face below its edge falls about seven yards; no hole in its floor; the way down goes over the edge; the shaft to the south leaves at the room's own level.
- 60808 is a narrow cleft in ice on the west side of its mountain, about five meters over the room it slides to; 119695 and 119696 on the north side, about five and eight meters over theirs.
- Every way of the four rooms leads where it led; no other room moves, or the moved ones are counted and named.
- A climb or cave way that gets no mouth names its reason in the bake.

## Validation

A Python test of the four rooms' floors and faces over the baked land, red before; the landing gate; after the bake pictures from 17394, 17501, 60181, 13539 and 13538, to the user.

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

## Origin, 2026-12-25

Found with FIX.1304 slice 2, by reading. The way is an open one (a silent climb); mouths_of() takes portals only, so the bake never tries a mouth there and gives no reason. FIX.1304 seats the knob for now. Source: storage/topics/bugfixing-1224b/1304c-findings.md.

## Capture

Capture rooms: 17501

## Corrected 2026-12-25

The ticket's premise was wrong (filed by Bugfixing). 17501: "The ventilation shaft ends in a cave, facing north. The caveentrance is located approximately seven yards up a sheer cliff face." The cave up the cliff is room 17501 itself; its south exit is the shaft going inward at the room's own level, its way down (17394) is the drop. Right would be: 17501 as a small cave open to the north, a rock face of about seven yards below its north edge, the drop over that edge and not a hole in the floor. That is an edit of one place (four rooms stand so: 17501 60808 119695 119696), not a mouth rule; not started, the user said hold. Done on fix/1735-shaft-mouth-1225 @ 3670b4f900: the bake names why a cave way got no mouth (4 ways: 17501 south, 3130 east, 9559 south, 104781 north); unreviewed, its test unrun. Findings: storage/topics/bugfixing-1224b/1735-findings.md

## Independent review 2026-12-25 · 3670b4f90062 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 3670b4f90062
- verdict: land
- check: test_wayin_drawn.py
- remaining: 17501 itself: the room up the cliff is not cured
- source: storage/topics/bugfixing-1224b/review-independent-1735.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decision 2026-12-30 (the user)

Asked: 'Should I rebuild those four caves up the cliff for the next bake?' (1 rebuild all four as the text says, 2 keep holding). The user: '1'. The hold of 25 Dec is lifted. Wanted: 17501, 60808, 119695 and 119696 each a small cave open to the north, about seven yards of rock face below its edge, the way down over that edge and not a hole in the floor. Next bake; pictures to the user afterwards.

## Correction to the decision, 2026-12-30

The question to the user described all four rooms by 17501's text; that was wrong for three. Read from data/map: only 17501 is a cave facing north about seven yards up a sheer face (down to 17394). 60808 (from 60181, exit west) is a narrow, icy cleft high on the WESTERN side, a slide of about five meters. 119695 (down to 13539) and 119696 (down to 13538) are narrow, icy clefts high on the NORTHERN side, falls of about five and eight meters. The user chose 'rebuild all four as the text says', so each is built by its own text: a cleft in ice, not a cave, for the three. The user is told of the correction in the same chat. No floor hole was shown for these three; only 17501's is proven. All three are death traps: nothing about that goes into public text beyond the room words.

## Study 2026-12-30 (Bugfixing)

Study written, no code (storage/topics/bugfixing-1230/1735-findings.md). 60808, 119695 and 119696 are drawn as nothing: death traps whose words say you fall are undrawn (ADR 0492, from 0142: "Nobody can stand in such a room, so there is nothing to draw"). Their words say otherwise: "With great effort, you have managed to reach a narrow cleft high upon the western side of the mountain", then the wind pushes you down. So the user's "1" of today and ADR 0492 contradict each other for these three; brought to the user with both quotes. 17501 is no death trap and is not touched by that question. All four need: a height read from the words' own measure, and a rule for a room the words put up a face; 60808 lies in a space patch and needs a height there or a hand entry. Waits on the answer; nothing goes into the coming bake.

## Decision 2026-12-30 (the user, the clefts)

30 Dec, the user's decision on the three icy clefts. Asked: 1 (recommended) draw them as narrow clefts high in the ice, with the drop over the edge, or 2 keep them undrawn. The user, 2026-12-30: '1. Recommended: draw them as narrow clefts high in the ice, with the drop over the edge. yes'. So 60808, 119695 and 119696 are drawn. ADR 0492 is narrowed, not dropped: a death trap whose words say one has reached a cleft high up is drawn; the bottom of a fall stays undrawn (58 of the 61 undrawn rooms). The ADR gets this as a revision in the same branch. A later bake.
