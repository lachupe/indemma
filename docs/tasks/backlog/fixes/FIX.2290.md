---
id: "FIX.2290"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "The recorded wire shows no line of a hidden command"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "df3f796365f0 2026-12-30"
landed_work: "4f63dac24e6a"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "13cd8ce2c81b", "verdict": "land", "check": ["quiet_room_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-162.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "df3f796365f0 2026-12-30"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2290 — With the Inventory window open the room's answer to the hidden examine shows in the Transcript every few seconds
## Goal and scope

Request: found 2026-12-29 by the Cockpit tickets session on the real wire format in a stand-in (client main 7faf72b0cd, library bb92635); the user on the same subject: "We need an option (on default) to hide the actual auto commands and their responses in transcript."
Outcome: a command the client sends by itself is hidden together with its whole answer, the room name and exits of examine included.
Depends on: none
Constraints: no bake; needs indemma-libs (the answer of a room display carries no mark, 2026-12-29)

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With the Inventory window open for a minute and the option on, no line of an examine the client sent itself shows in the Transcript; the player's own examine shows whole.
- With the option off both the command and its answer show, so nothing stands there unexplained.
- Whether an examine every 5 s is needed while nothing changed in the room is answered with a count (inventory.gd room_query, STALE_MS).

## Validation

A smoke with the recorded wire, red before. Audit script: storage/readings/live-marked-reads/audit.py.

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

## Independent review 2026-12-29 · 13cd8ce2c81b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 13cd8ce2c81b
- verdict: land
- check: quiet_room_smoke
- source: storage/topics/bugfixing-1224b/review-independent-162.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec: review 162 LAND for indemma-libs @ 1af68f39c3 and the client @ 13cd8ce2c8; both are needed. Live check ordered from Live testing (board f2b3fbf8ccd2), together with FIX.2195. Left: FIX.2335.

## Decisions and evidence

29 Dec: independent reviews 162, 164 and 165: LAND for the one library branch indemma-libs fix/quiet-rest-1229 @ 0a6c00395f4257df67547957c45dc54a4df58cc0 (library main 59e58cf merged, suite 41 of 41, storage/rented/results/main-1229-165727-3234626). Live check ordered from Live testing (f2b3fbf8ccd2, ae92c168b4ea).

## Decisions and evidence

29 Dec 19:57-20:04, tried live by the Live testing session (client 13cd8ce2c8, library 0a6c00395f, room 117091; board 32cd60ad277b): 60 s with nothing typed and the login too show no info, stat or score block; typed info, stat, look, examine and inventory show once and whole; an open inventory window reads the room once, hidden; the option off shows the automatic commands, on hides them. Not tried: drop, get, scout.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
