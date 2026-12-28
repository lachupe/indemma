---
id: "FEAT.866"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"live": "With consent on both sides, a groupmate's figure and portrait show the avatar and body that player chose; without it, today's guess stays."}
topic_plan: "self"
fast_check: "avatar and group frame smokes with a shared, a missing and a damaged value"
deep_check: "two clients in one group, with and without consent"
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
landed: "6b45927ce4d8 2026-12-28"
review: {"reviewer": "indemma-reviewer (sharing-1228)", "model": "opus", "day": "2026-12-28", "sha": "e9f0661b6aed", "verdict": "land", "check": ["player_looks_smoke"], "source": "<storage>/topics/sharing-1228/review-865-866-867.md", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "landed": "6b45927ce4d8 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.866 — Players who use Indemma see each other's chosen avatar and body, if both agreed
## Goal and scope

Request: The user, 2026-12-28 (session Improvement): "how to share avatar, body may be other things between players using indemma: Edit chars description, add a little semi-hidden note, which indemma can read, examine everyone when not in pk; when you get grouped, send group tell something like 'My pleasure, dwarf XY in your service' (just an example) with information enough for indemma to recognise which player body and avatar is in use. May be both? Ask for consent".
Outcome: Another player's figure and portrait are the ones that player chose. The way it travels is still to be decided by the user: the project's server, a group greeting, a note in the description, or several.
Depends on: the consent ticket of the same day
Constraints: MUME rules (https://mume.org/rules/actions, /rules/robots, /rules/whois, /rules/interrace): no automatic command that answers another player's doing, nothing that tells one side who is online or where; out-of-game information to group members of the same side is allowed.

Fact and owner: new: another player's chosen avatar; today AvatarCatalogue (own profile) and AvatarPortrait.find_avatar (a guess from sex and class)

## Acceptance

- With consent on both sides, a groupmate's figure and portrait show the avatar and body that player chose; without it, today's guess stays.
- Nothing shared says who is online, where anybody is or whom a player met.
- An unknown, damaged or impossible value (wrong race) falls back to today's guess.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Decision of the user 2026-12-28

Asked which way avatars should travel (server, group greeting, description note), the user: "Ok, lets to an introduce myself button and gtell recognition. This way, btw, everyone can use it to mess with you recon. But it will be fun at least". So: a button the player clicks sends one group tell; other clients read it. No server, no note in the description, nothing sent by itself. That anybody can type such a greeting and choose a look is accepted.

## Independent review 2026-12-28 · e9f0661b6aed · indemma-reviewer (sharing-1228)

- reviewer: indemma-reviewer (sharing-1228)
- model: opus
- day: 2026-12-28
- sha: e9f0661b6aed
- verdict: land
- check: player_looks_smoke
- source: <storage>/topics/sharing-1228/review-865-866-867.md
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
