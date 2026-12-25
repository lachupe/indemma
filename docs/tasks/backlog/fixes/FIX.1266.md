---
id: "FIX.1266"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Group panel parses and displays real member names and stats from MUME group output"}
topic_plan: "self"
fast_check: "Focused GDScript/C++ group manager smoke test"
deep_check: "quick_gate.sh"
requests: ["5e74992b9127ce35fb842c7c30eeff9d"]
landed: "6cca13d2baf9 2026-12-22"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI", "agy-ca702afd"]
review: {"reviewer": "fresh reviewer agent (indemma-reviewer)", "model": "opus", "day": "2026-12-22", "sha": "7c984eceeaa7", "verdict": "land", "check": ["group_window_smoke", "protocol_decoder_smoke"], "source": "side-session notes, review-six-tips-1222.md, 2026-12-22; restored 2026-12-23, wiped by the void print check (FIX.1571)", "landed": "6cca13d2baf9 2026-12-22", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1266 — Group menu shows only 'someone' and no stats
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Group window/menu parses MUME group output and displays real member names and stats instead of only 'someone' with empty stats.

## Validation

- `tests/group_window_smoke.gd`
- `tests/protocol_decoder_smoke.gd`
- `tests/group_manager_smoke.gd` (or focused group state/window smoke test)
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
- Request `5e74992b9127ce35fb842c7c30eeff9d` (2026-12-18T21:41:50.302Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > group shows ony "someone" ion the menu and no stats, check the logs

## Request picture

- `<keep>/finds/request-pictures/5e74992b9127ce35fb842c7c30eeff9d.webp` (Lodging Foyer (117080))

## Independent review 2026-12-18 · a2bdca4079 · fresh reviewer 5400f74f (Antigravity subagent)

- reviewer: fresh reviewer 5400f74f (Antigravity subagent)
- day: 2026-12-18
- sha: a2bdca4079
- verdict: land
- check: group_window_smoke, protocol_decoder_smoke
- source: reviewer's own transcript, Antigravity session 5400f74f (verdict PASS at a2bdca4079)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 5e74992b9127ce35fb842c7c30eeff9d (<keep>/finds/remote/records), room 117080, camera pose 3487.87:6.6:1181.92:0.7:28.4, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing a2bdca40794a 2026-12-19. The review of 2026-12-22 and its named check stand.

## Taken up 2026-12-22

The UX session checks from code and that evening's recording whether main fixes this, on branch fix/log-group-1222 (worktree mume3d-loggroup1222); findings in <storage>/topics/ux-review-1221/verify-1264-1266-1268.md.

## Checked 2026-12-22

Cause fixed on main by a2bdca4079 (a number as label made the whole Group.Add drop). Gap closed on fix/log-group-1222, 6cca13d2ba: the player's own entry comes without a name and now reads 'you', not 'someone (you)'.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 5e74992b9127ce35fb842c7c30eeff9d)

## Independent review 2026-12-22 · 7c984eceeaa7 · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 7c984eceeaa7
- verdict: land
- check: group_window_smoke, protocol_decoder_smoke
- source: side-session notes, review-six-tips-1222.md, 2026-12-22
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5

## Verification 2026-12-22: failed

The landing efd2add3708f names it in a `Fixes:` trailer, but its rooms (117080) printed the same before and after the package (tools/room_changes.py show FIX.1266): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The 'Verification 2026-12-22: failed' above is void. It came only from an unchanged room print, and the landing efd2add3708f baked nothing, so no room could change (FIX.1571). It also removed the stored review; the same review of 2026-12-22 is recorded again below, unchanged.

## Independent review 2026-12-22 · 7c984eceeaa7 · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 7c984eceeaa7
- verdict: land
- check: group_window_smoke, protocol_decoder_smoke
- source: side-session notes, review-six-tips-1222.md, 2026-12-22; restored 2026-12-23, wiped by the void print check (FIX.1571)
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
