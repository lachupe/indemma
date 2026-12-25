---
id: "FIX.1268"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Incoming and outgoing group tells appear in both the main log and communications group tab"}
topic_plan: "self"
fast_check: "Focused GDScript comms/group-tell routing smoke test"
deep_check: "quick_gate.sh"
requests: ["369f64885e955f6e9b420192bdb87190", "851f8fdb845ef97698936dbf56345700"]
landed: "329682fa9c20 2026-12-22"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI", "agy-ca702afd"]
review: {"reviewer": "fresh reviewer agent (indemma-reviewer)", "model": "opus", "day": "2026-12-22", "sha": "7c984eceeaa7", "verdict": "land", "check": ["log_hookup_smoke", "wave4_text_core_smoke"], "source": "side-session notes, review-six-tips-1222.md, 2026-12-22; restored 2026-12-23, wiped by the void print check (FIX.1571)", "landed": "329682fa9c20 2026-12-22", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1268 — Group tells do not appear in log or communications group tab
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Player's own outgoing group tells and incoming group tells appear in the main log.
- Group tells also land in the Communications drawer's Group tab.

## Validation

- `tests/log_hookup_smoke.gd`
- `tests/wave4_text_core_smoke.gd`
- `tests/comms_drawer_smoke.gd` (or focused comms/group-tell smoke test)
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `369f64885e955f6e9b420192bdb87190` (2026-12-18T21:44:01.093Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > group tell didnt show up in the log, my group tell
- Request `851f8fdb845ef97698936dbf56345700` (2026-12-18T21:51:59.121Z, install `2d367134`), rooms: White Timber House (117705)
  > group tells did not land in communications / group tab

## Request picture

- `<keep>/finds/request-pictures/369f64885e955f6e9b420192bdb87190.webp` (Lodging Foyer (117080))
- `<keep>/finds/request-pictures/851f8fdb845ef97698936dbf56345700.webp` (White Timber House (117705))

## Independent review 2026-12-18 · 4ffa659708 · fresh reviewer 8315921a (Antigravity subagent)

- reviewer: fresh reviewer 8315921a (Antigravity subagent)
- day: 2026-12-18
- sha: 4ffa659708
- verdict: land
- check: log_hookup_smoke, wave4_text_core_smoke
- source: reviewer's own transcript, Antigravity session 8315921a (verdict PASS at 4ffa659708)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 369f64885e955f6e9b420192bdb87190 (<keep>/finds/remote/records), room 117080, camera pose 3486.24:17.32:1194.52:4.3:35.2, field of view 40; request 851f8fdb845ef97698936dbf56345700 (<keep>/finds/remote/records), room 117705, camera pose 3504.03:14.07:1156.15:359.9:35.4, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 4ffa6597089f 2026-12-19. The review of 2026-12-22 and its named check stand.

## Taken up 2026-12-22

The UX session checks from code and that evening's recording whether main fixes this, on branch fix/log-group-1222 (worktree mume3d-loggroup1222); findings in <storage>/topics/ux-review-1221/verify-1264-1266-1268.md.

## Checked 2026-12-22

Fixed on main by 4ffa659708 (MUME does not echo the own group tell). Gap closed on fix/log-group-1222, f17d8f3e44: a short or repeated group tell was dropped as a copy.

## Left 2026-12-22

The own group tell is shown even when MUME refuses it (no group): no recording holds the refusal line. Needs one recorded 'tell group x' sent without a group; the user's own character only, so not at night.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 369f64885e955f6e9b420192bdb87190, 851f8fdb845ef97698936dbf56345700)

## Independent review 2026-12-22 · 7c984eceeaa7 · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 7c984eceeaa7
- verdict: land
- check: log_hookup_smoke, wave4_text_core_smoke
- source: side-session notes, review-six-tips-1222.md, 2026-12-22
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5

## Verification 2026-12-22: failed

The landing efd2add3708f names it in a `Fixes:` trailer, but its rooms (117080 117705) printed the same before and after the package (tools/room_changes.py show FIX.1268): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The 'Verification 2026-12-22: failed' above is void. It came only from an unchanged room print, and the landing efd2add3708f baked nothing, so no room could change (FIX.1571). It also removed the stored review; the same review of 2026-12-22 is recorded again below, unchanged.

## Independent review 2026-12-22 · 7c984eceeaa7 · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 7c984eceeaa7
- verdict: land
- check: log_hookup_smoke, wave4_text_core_smoke
- source: side-session notes, review-six-tips-1222.md, 2026-12-22; restored 2026-12-23, wiped by the void print check (FIX.1571)
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
