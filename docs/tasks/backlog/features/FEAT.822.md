---
id: "FEAT.822"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "last_teller_smoke: who, where and channel names offered, tells first then recency, Tab picks"}
topic_plan: "self"
fast_check: "tests/last_teller_smoke.gd"
deep_check: "tests/window_front_smoke.gd"
landed: "56285f8c7db9 2026-12-27"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["last_teller_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-112.md", "landed": "56285f8c7db9 2026-12-27", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.822 — Tell prompt: names from who, where and everywhere heard; Tab picks too
## Goal and scope

Request: the user, 2026-12-27: "\"T\" prompt opens tell propmpt. Its suggestion should remember names seen everywhere. On where on who and recency and latest tells from them or you are most important. Also space selects suggestion and tab also selects suggestion in tha prompt"
Outcome: the pick box of the tell prompt (T) offers every player name the client has read this session: `who` and `where` output, every channel's speaker, the room, the group, narrates, tells. Tab picks the highlighted name as Space does.
Builds on: FEAT.784 (the ranked list, type to filter, Space). Its "just current session" stands; nothing is kept between sessions.

Fact and owner: `comm.tellers` (src/runtime/session/last_teller.gd Candidates, src/runtime/app/command_runner.gd); `input.prompt` (src/runtime/hud/prompt_field.gd)

## Acceptance

- A private tell, received or sent, ranks its name above every other name; among them the latest first.
- All other names follow by how recently they were seen or heard. A long `who` never pushes a tell partner out of the memory.
- Names in the output of `who` and `where` are offered, titles and tags left off; no mob, enemy, room or zone word and not the player's own name.
- Names heard on the other channels (say, yell, narrate, song, prayer, group) are offered.
- Tab in the name box picks the highlighted name and moves to the message, as Space does; Tab with nothing to pick does not leave the prompt.
- Typing to filter, Up, Down, Enter, Escape, R and any other `#prompt -pick=VAR` work as before.

## Validation

- check: last_teller_smoke
- check: window_front_smoke
- check: client_bindings_smoke

## Decisions and evidence

- `who` and `where` names come from FEAT.801's reader (branch feat/who-where-tell-1227), which calls `CommandRunner.note_people(names)`; this ticket stays open until that is in.
- Session memory only: the user, 2026-12-25 ("skip last one for now, just current session"), not reversed on 12-27.

## Handoff / resume

Next action: Sonnet worker in worktree mume3d-tell-names, branch feat/tell-names-1227, together with FIX.2056.

## Independent review 2026-12-27 · b30a82178790 · reviewer-1227

- reviewer: reviewer-1227
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: b30a82178790
- verdict: hold
- check: last_teller_smoke, window_front_smoke
- remaining: one-word mobs that speak are offered (last_teller.gd speaker); who/where names via note_people (FEAT.801)
- source: <storage>/log-blank-lines-1227/review-tell-names.md
- holders: reviewer-1227
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## Independent review 2026-12-27 · 3f93916b5fb1 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 3f93916b5fb1
- verdict: land
- check: last_teller_smoke, client_bindings_smoke
- source: <storage>/reviews-1227/review-tell-names-822.md
- held_by: reviewer-1227
- answers: who/where names wired via note_people (b58683bd5f); one-word speaking mobs refused via command_runner.gd:known_as_mob() (73c4e748f0), keeping tell partners and players in room/group; last_teller_smoke 2/2 passed
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · 73c4e748f0ce · reviewer-1227

- reviewer: reviewer-1227
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: 73c4e748f0ce
- verdict: land
- check: last_teller_smoke, client_bindings_smoke
- source: <storage>/log-blank-lines-1227/review-tell-names.md
- recorded_by: 1cb99d09-4418-5005-b37b-87790bdf2f35

## Known limit 2026-12-27

A player from who/where whose name equals a shipped mob's (elrond, clint, bulag) is refused unless in the room, in the group or a tell partner. who and where list players only, so their names could pass unasked. Low; second review at 73c4e748f0.

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: last_teller_smoke
- source: storage/topics/bugfixing-1224b/review-independent-112.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
