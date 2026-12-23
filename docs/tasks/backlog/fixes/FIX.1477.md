---
id: "FIX.1477"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A hidden read that waited its turn is answered"}
topic_plan: "self"
fast_check: "quiet_read_smoke"
deep_check: "landing gate"
landed: "40486f6a32d0 2026-12-23"
landed_work: "40486f6a32d0"
implementers: ["144fc91b-325c-4a73-8b62-5aa2fdbf9f87", "FIX.1477, 1520: lost hidden reads, quaff and draw", "Laptop Stabilization"]
review: {"reviewer": "independent Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "40486f6a32d0", "verdict": "land", "check": ["quiet_read_smoke"], "source": "storage/topics/stabilize-1223/review-1477-1520.md", "landed": "40486f6a32d0 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1477 — A hidden read that waited its turn is refused by the core as not idle and lost, the player's Refresh skills too
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A hidden read that waited its turn is answered and its reply reaches the player's lists; none is refused by the core as not idle and lost.
- Refresh skills works the same way (quiet_read_smoke).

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

## Note 2026-12-22

Found by MUME Testing 2026-12-22, checked by Client in both sources. The core takes a hidden read only when 500 ms have passed since the last line sent (mumeproto CommandList.cpp:449 settled(), SETTLE_MS; CommandRunner.cpp:368 refuses 'not idle'). quiet_read.gd finish() calls send_next() in the instant the reply arrives, so after any reply faster than half a second the next read is refused. HELD_SOURCES go back to held and are tried again; every other read (Refresh skills, trade and examine reads) is lost. Seen on the wire against the stand-in MUME: storage/play-server/20261222-080927-check-864101/wire.jsonl lines 128-131, 142-144; not seen in live logs. Second fault: while the login's prac is held, Refresh skills returns Way.NONE (waiting_for) and nothing tells the player. By MUME Testing's reading the quiet_read smoke misses the first one because its replies are fed without the core's half second. Proposal: the next read goes half a second after the last one went; a queued read refused as not idle is tried once more; Refresh skills takes over the held prac instead of being dropped. No blocking wait, the time is looked at in tick(). Check: plan spam-in-replies, last case (feat/707-spam-plan @ 400a967393). See FEAT.715 for the whole channel.

## Note 2026-12-22

Still red on main b5ce105c27 with libraries 780a841e14 (2026-12-22 23:50): tools/play_server.py check spam-in-replies, last case, 'expect 10s from=client stat': the client never says stat. The plan's other cases pass, so this ticket's fix turns it green.

## Note 2026-12-23

Cause: the core takes a hidden read only when 500 ms have passed since the last line sent, but QuietRead.finish() sent the next one in the instant a reply arrived, so it was refused as not idle and every read outside HELD_SOURCES was lost. Refresh skills did nothing while the login's prac waited. Now the next read goes half a second after a reply; one refused as not idle after waiting its turn is tried once more; a read the player asks for takes over the waiting automatic one. Branch fix/1477-hidden-reads-1223 @ 40486f6a32. Checked: 18 smokes, among them quiet_read_smoke, and the play check spam-in-replies (stand-in server); not tried on live MUME.

## Independent review 2026-12-23 · 40486f6a32d0 · independent Opus reviewer

- reviewer: independent Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 40486f6a32d0
- verdict: land
- check: quiet_read_smoke
- source: storage/topics/stabilize-1223/review-1477-1520.md
- recorded_by: 412d9d25-47c6-4343-bc8b-0c49261fa238

## Note 2026-12-23

Handed over in the bundle land/small-fixes-1223 @ cbf4099e53, gate 18 of 18 green (2026-12-23)

## Independent review 2026-12-23 · 40486f6a32d0 · independent Opus reviewer

- reviewer: independent Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 40486f6a32d0
- verdict: land
- check: quiet_read_smoke
- source: storage/topics/stabilize-1223/review-1477-1520.md
- recorded_by: unregistered
