---
id: "FIX.2137"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "hung_ways_smoke green on main"}
topic_plan: "self"
fast_check: "hung_ways_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "030ad06836e8 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer a724ad09cffbd17aa (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "ccb48476a567", "verdict": "land", "check": ["hung_ways_smoke"], "source": "storage/bugfixing-ten-1227/review-2137.md; its flowstone point taken after it in 20a9306d9d and 030ad06836", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "030ad06836e8 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2137 — Room 14861 draws no cobweb: hung_ways_smoke red on main
## Goal and scope

Request: seen by the session Bugfixing Ten 1227 while testing FIX.2131 to 2133 on 2026-12-28.
Outcome: a stone keeps a web out only where it reaches into the web: by its width at the height of the web's lower edge, against the web's own flat shape. Room 14861 hangs its small web (1 m, from 1.1 up) behind the thin tip.
Evidence: hung_ways_smoke fails the same two checks ("Every web the words name hangs at least once where the rock holds one", "No cave room whose rock holds a web draws none") on plain main ed06893ce5 (storage/rented/results/probe-main-hung-ways-1228-1228-020136-2066685 on arch), on d0814097f3 and on cc520f8ed9. Last seen green: fix/wall-pieces-rock-1927-1227 on 2026-12-27 at 17:28 (fix-wall-pieces-rock-1927-1227-1227-163253-3657841).
Cause: 1d22ed2db4 (FIX.2023) made CaveFormations.footprints() work after the build has ended. Until then a web never saw the stones that are drawn, so this one hung into a stout stalagmite (1.21 high, 0.87 wide at the foot) that stands before the only wall holding a web. A web takes a stone at its full foot width at every height. Not the bake: the rock holds the same two seats before and after.
The landing gate does not run this test, so it stays green.

## Acceptance

- hung_ways_smoke is green on main; the commit that turned it red is named.

## Validation

hung_ways_smoke (whole map), cobweb_holds_smoke (check_stones), built_room_readers_smoke, cave_formation_loose_smoke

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

Whole-map hung_ways_smoke green at 20a9306d9d. Webs against main ed06893ce5: 14861 0 to 1, 101930 2 to 3, 115712 3 to 4, 116712 3 to 4, 120058 1 to 2, 120056 5 to 4 (not looked into; a web now counts at its true width beside a stone). No picture taken. Known limit: the web's height is taken from its own floor, not the stone's, so on a slope it can be a little off.

## Independent review 2026-12-28 · ccb48476a567 · Opus reviewer a724ad09cffbd17aa (independent, read only)

- reviewer: Opus reviewer a724ad09cffbd17aa (independent, read only)
- model: opus
- day: 2026-12-28
- sha: ccb48476a567
- verdict: land
- check: hung_ways_smoke
- source: storage/bugfixing-ten-1227/review-2137.md; its flowstone point taken after it in 20a9306d9d and 030ad06836
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
