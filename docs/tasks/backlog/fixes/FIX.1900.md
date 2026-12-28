---
id: "FIX.1900"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "Logs in 12356 lie on dry land"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/bugfixing-ten-all-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-all-1228", "started": "2026-12-28T02:06:40Z"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
review: {"reviewer": "Opus reviewer a6bf2aa530808fbf3 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "4c17cdca1aaa", "verdict": "land", "check": ["props_smoke"], "source": "storage/bugfixing-ten-1227/review-1900.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
---

# FIX.1900 — Logs drawn as props stand under the water in 12356: the log kind has no rule to lie on dry land
## Goal and scope

Outcome: a log a room names as lying there is drawn on dry land where the room has some, not under the water; seen in 12356.
Exclusion: no bake.

## Acceptance

- In 12356 the logs lie on dry land; a room with no dry land keeps what it has today, and the ticket says what that is.
- Logs the words put in the water stay there.

## Validation

props_smoke with a case for a log beside water

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

2026-12-28. Room 12356's words: "A few fallen trees remain lodged near an eroding slope". The log kind had no rule for dry land, so its place at the north edge stood in the water.
Rule: a log whose words name a bank, shore, beach, ledge, slope or water's edge, and nothing in the water, lies where the game draws no water over its centre or rim (src/runtime/ground/water_quads.gd, the rule of the drawn sheet itself). A named side is kept where it has dry ground, else the nearest dry ground. Kinds and words: data/props/ashore.json. Logs the words put in the water stay there.
A room with no wholly dry place keeps today's place: 105840, its six logs unchanged. A "least wet" rule would need a threshold picked by hand.
Rooms whose words ask for it: 5538, 12356, 16577, 104337, 105839, 105840. Logs that move: both of 12356, one of 104337, both of 105839.
No bake. Not covered: a later reseat of props still does not ask about water. Review: storage/bugfixing-ten-1227/review-1900.md.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-28 · 4c17cdca1aaa · Opus reviewer a6bf2aa530808fbf3 (independent, read only)

- reviewer: Opus reviewer a6bf2aa530808fbf3 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 4c17cdca1aaa
- verdict: land
- check: props_smoke
- source: storage/bugfixing-ten-1227/review-1900.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
