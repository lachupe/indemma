---
id: "FEAT.836"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"live": "Paired sessions with Khadir compare marked info, info, score and stat against no-command intervals and classify matching Group.Update movement reports"}
topic_plan: "self"
fast_check: "paired synthetic logs"
deep_check: "two real synchronized sessions"
implementers: ["Codex"]
review: {"reviewer": "secondclient", "model": "Codex high", "day": "2026-12-27", "sha": "e00f9851a799", "verdict": "land", "check": ["live_capture_smoke", "quiet_read_smoke"], "remaining": "Paired test with Khadir and timestamp alignment still required.", "source": "<storage>/readings/indemma-info/second836.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
requests: []
dropped_requests: ["FIX.2066"]
---

# FEAT.836 — Paired session evidence for Khadir’s info, score and stat against Group.Update movement
## Goal and scope

User, 27 December 2026: “Wait, if Khadir also uses Indemma and his client requests info every 10 seconds, do I get his updated moves via Group.Update as well? Can you check this?” “Ok, add a ticket for this. Lets make sure we log everything we need on both sides and check it next time we play together with Khadir.”

Before next joint play, verify both builds have marked quiet v2. Relates to FIX.2066, FIX.2091, FIX.2092, FIX.2095 and FEAT.819. The recorded group member was Kwadír. Resolve identity from Group.Set and Group.Add each session, never assume a fixed ID.

## Acceptance

- Both clients record timestamped outgoing requests and incoming results. Check LiveCapture all-log on both sides before play. QuietRead dispatch still needs a minimal outgoing event with id, kind, marked flag and automatic/manual origin. Distinguish client dispatch from core refusal or completion. Preserve existing password suppression. No new gameplay commands, private chat export or automatic transfer of logs.
- Retain timestamp with UTC offset, clock skew check, client and core version, Char.Vitals, MMapper.Input.Reply id, complete/status, returned mp/maxmp and condition, MMapper.Char.Score and Stat, Group.Set/Add/Update/Remove with identity, mp/maxmp, mp-string, room change, posture and unrelated condition changes. Include both roles and rotated files. Use the same observed group events to align clocks. Compare the incoming Group.Update before merging against the card state.
- During the next joint play with consent, outside combat, vary moves within Steadfast. Stand still together and observe several normal marked info polls with changed exact counts. Also compare ordinary info, score and stat separately with quiet no-command intervals. Record actual dispatches, including skipped polls or concurrent requests. Repeat in reverse. Keep unrelated movement, condition transitions, recovery, refusals, disconnection and ambiguous windows separate.
- Compare matching exact counts and latency on the observer connection around each successful request, including updates arriving before the sender’s reply. Report matches, misses and controls by command. An unchanged number, a missing log, or a coincident word transition cannot prove or disprove propagation. Document the result before proposing client sync.

## Validation

Test paired synthetic records with skew, id changes, late and failed replies, word transitions and controls. Final verification requires two real logs. Keep raw recordings local and share only minimal extracted fields with consent.

## Decisions and evidence

The 12:51:05 recording from 27 December included 108 Group.Update packets with moves for id 2. Of these 106 included mp-string and two coincided with other status changes. One side cannot establish causation. LiveCapture already stores inbound GMCP and typed commands. QuietRead.dispatch calls send_package directly, bypassing the typed command tap. The ten-second interval is conditional.

## Handoff / resume

Open. Add and verify outgoing instrumentation, then collect paired evidence during the next session. No private logs in Git.

## Independent review 2026-12-27 · e00f9851a799 · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: e00f9851a799
- verdict: land
- check: live_capture_smoke, quiet_read_smoke
- remaining: Paired test with Khadir and timestamp alignment still required.
- source: <storage>/readings/indemma-info/second836.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Note 2026-12-27

Instrumentation in fix/vitals-joint-1227 @ e00f9851a7991ba353559db9fd1289f25e414e2f. Local capture only. Check both players have Capture everything MUME sends enabled. New all-log header gives timezone offset. A # vital-request JSON line gives id, verb, marked and auto immediately before dispatch. Correlate with MMapper.Input.Reply by ID and exclude refusals and missing completions. No assumption of exact ten-second cadence. Session time alignment and the live experiment remain open.

## Request link 2026-12-27

The earlier moves ticket is evidence only. This chat asks for a separate experiment on propagation between players. (requests none. dropped FIX.2066, which held camera in room 532 at 115:45.92:270.65:0:45.8)

## Note 2026-12-27

LiveCapture passed 69 checks on e00f9851a7, quiet_read_smoke passed. Included on integration/release-050-joint by 09e4f29068. Full branch gate has three failures outside the delta, sent to coordinator 2bbeb3b5cba5. Keep open until the comparison is recorded. Do not send additional requests automatically.
