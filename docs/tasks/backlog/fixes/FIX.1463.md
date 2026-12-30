---
id: "FIX.1463"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Angmar's keep 28 and the spiders' trunk 17 wear no house lid"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Look at rooms 28 and 17 after the bake"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
landed: "cddeff84f3d9 2026-12-30"
landed_work: "1f7e3df2f877"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1463 — Passages and roads under a house roof: Angmar's keep (28) and the spiders' trunk (17) wear old house lids
## Goal and scope

Request: found by the houses-everywhere survey, 2026-12-22 (House kit).
Outcome: roads and passages that carry an old house lid (Angmar's keep 28, the spiders' trunk 17) get the roof their place asks for: fort kit or cave, not a house. Owners: the fort kit and Caves. List: storage topics/feat-633/review-43/claude-1221/everywhere.md section 7.3 and everywhere/places.md.
Depends on: none

## Acceptance

- No road, passage or web room draws a house lid, and none is left open to the sky by the change.

## Validation

Tests: not named, not decided. Look at Angmar's keep (28) and the spiders' trunk (17) after the bake; list in storage topics/feat-633/review-43/claude-1221/everywhere.md section 7.3.

Capture rooms: 28, 17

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

## Closing review 2026-12-25

Held. The trunk half is proven (106310, 107037 are off the old drawer). Missing: the Angmar roads and passages 102796, 102797, 102824, 102825, 102830, 102835 still sit on drawer roof_older (flat slabs, no gable). Decide with the owner whether the flat stone lid is the roof asked for (user note on 102825, MAPEDIT.47: 'It is a citadel, so need roofs'). Cheapest proof: census on the nb1224c store, then an orbit of 102825 and 102797 once the roof is named.

## Seen on main 2026-12-30 (Bugfixing)

Picture run on main bfe3f8e1bf (storage/topics/bugfixing-1230/pics-main-bfe3f8e1bf: angmar-a, angmar-a-in, angmar-b): 102797 Dark Road lies under the citadel's flat stone roof, joined to it; 102825 Passage too. No question for the user is left: MAPEDIT.47 holds the user's words ('It is a citadel, so need roofs') and that the Dark Roads and the Black Square are 'walled, open on top: the user's 2026-10-15 answer'. So the passages, checkpoints and halls (INDOORS) keep the flat stone roof, and the roads and squares (CITY: 102796, 102797, 102799-102807, 102816-102823) stand open. 102797's roof is a step back from 16 Oct; only 102797 and 102825 were looked at. Look for what replaced map_buildings.off_streets().

## Note 2026-12-30

House kit, 2026-12-30: decided by the texts and MAPEDIT.47: passages 102824, 102825, 102830, 102835 keep a roof ("rounded ceiling", "barrel roof"); the Dark Roads and the Black Square are open on top. Being built on fix/1463-angmar-roads-1230 for a later bake.

## Note 2026-12-30

On house-kit/next-bake2-1230 @ 52a7848dc8 for the 14:30 bake if its gate is green; review LAND

## House kit check 2026-12-30

Fix cddeff84f3 is on main. In tonight's world the Dark Roads are open and the covered passages 102824, 102825 and 102835 keep their roofs. The spiders' trunk half was proven on 25 December.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
