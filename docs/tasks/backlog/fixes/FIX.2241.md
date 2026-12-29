---
id: "FIX.2241"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "room_steps_smoke: Shift with W A S D walks about though Shift+W is bound to a game command; a refused walk names its reason", "live": "the user holds Shift and W in the Observatory in Rivendell and walks about"}
topic_plan: "self"
fast_check: "room_steps_smoke"
deep_check: "landing gate"
implementers: ["ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"]
landed_work: "6d5cfbd46989"
review: {"reviewer": "indemma-reviewer a0cd3d0ace7452482", "model": "opus", "day": "2026-12-29", "sha": "6d5cfbd46989", "verdict": "land", "check": ["room_steps_smoke"], "remaining": "the user confirms that Shift and W walk on their own machine: the cause is likely, not proven", "source": "<storage>/topics/chasm-light/keys-review.md", "topic": {}, "recorded_by": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "landed": "6d5cfbd46989 2026-12-29"}
landed: "6d5cfbd46989 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2241 — Shift stepping gives way to a player's own Shift+letter binding and refuses without a word
## Goal and scope

Request: the user, 2026-12-28, in 0.5.1: "I enabled it, but it still does not work"; "I am in a room with only exit D, shift + W doesnt move me"; "Observatory in rivendell"; "But the whole idea was to walk freely, around the room, as in normal fps game or so".
Outcome: with the developer switch on, Shift with W A S D always walks about in the room; a refused walk says why. The switch stays off by default.
Depends on: FEAT.846
Constraints: nothing leaves the room while Shift is held.

Fact and owner: none new; `src/runtime/app/room_steps.gd:walk_on` decides which key walks.

## Acceptance

- Shift with W A S D walks about though the player bound Shift+W to a game command.
- A walk that cannot start names its reason on the screen.
- The user walks about in the Observatory in Rivendell with Shift and W.

## Validation

- `room_steps_smoke`: `whatever_the_letters_are_bound_to`, `a_refusal_says_why`.
- Live: the user, in the first build that holds the fix. The cause on their machine is likely, not proven.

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

## Request and findings 2026-12-29

The user, 2026-12-29, release 0.5.1, switch on, Observatory in Rivendell (8058): "I enabled it, but it still does not work"; "It says not connected to the mapper"; "I am in a room with only exit D, shift + W doesnt move me"; "But the whole idea was to walk freely, around the room, as in normal fps game or so". Measured: in 8058 the walk itself works, 8.0 units in all eight directions, nothing refused (probe/room-steps-1229). So the press does not reach it. Likely, not proven on the user machine: RoomSteps.takes() gave way to a player binding on Shift+letter, whose line then went out and answered "Not connected to MMapper." Changed: with the switch on Shift with W A S D always walks, and a refusal says why.

## Independent review 2026-12-29 · 6d5cfbd46989 · indemma-reviewer a0cd3d0ace7452482

- reviewer: indemma-reviewer a0cd3d0ace7452482
- model: opus
- day: 2026-12-29
- sha: 6d5cfbd46989
- verdict: land
- check: room_steps_smoke
- remaining: the user confirms that Shift and W walk on their own machine: the cause is likely, not proven
- source: <storage>/topics/chasm-light/keys-review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
