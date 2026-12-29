---
id: "FIX.2120"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "An ended effect goes after a foreign line behind stat; a line inside info drops no wound"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "Bugfixing Ten 1227", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2120 — A line right after a whole stat leaves an ended effect standing; info can still drop wounds
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: an effect that ended goes from the panel although a line follows the stat without a blank line; a line inside the effects list of info drops no tracked wound.

## Acceptance

- A test of indemma-libs holds both cases, and the FIX.2093 cases of a fight line, a disconnect and a listed wound.

## Validation

Checks: the CharLines tests of indemma-libs.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-28 14:05 (CET), handed to the session Bugfixing
Commit: indemma-libs fix/2120-ended-effects-1228 @ 902582fe8ac6fd694a0df78d2fbdd934e149b6ec (public repository indemma-libs, not the game)
Request words: none of the user; found by sessions.
Cause: player logs 2013-2026 (3,188 lists) show that a game line follows a FINISHED effects list and does not cut it; the reader took it for a cut.
Implemented: one rule for stat and info: a foreign line is published at once and the list stays open; a blank line or prompt means it was whole, a further row means it was interrupted. 902582fe8a answers the second review: a line that changes an effect (flee, less protected, bleeding) closes the held list as unknown, so old values do not overwrite new ones; the last wimpy and the last pools win.
Validation: 247ee95c4f: 39 of 40 tests, ProtocolVocab is red on main too, but its review says REWORK (storage/bugfixing-ten-1228/review-2120b.md on arch). 902582fe8a: NOT TESTED and NOT REVIEWED; its queued run was cancelled for this handover.
Next action: run storage/bugfixing-ten-1228/libs2120-final-run.sh on arch (red against 247ee95c4f and green, C++ only), then a fresh review of 247ee95c4f..902582fe8a, then the landing in indemma-libs. No bake.
Blockers / unverified: not seen live; docs/specs/mmapper_frontend_protocol_spec.md in the game repository needs its wording updated (an info Score can lack effects without complete:false); 70928ed and 247ee95 carry the same Changelog line, it must be listed once; b5e3988, 70928ed and 247ee95 already say Fixes, so do not run land_stages.py for libs before the tip is right.

## What the review found

From the review of indemma-libs land/libs-joint-1227b (<storage>/readings/libs-joint-1227/review.md), traced in the code, not seen live. (1) A foreign line directly after a whole stat, with no blank line between, marks the stat incomplete, so an effect that ended silently stays shown until the next clean stat. The automatic combat reads of FEAT.838 make this more common. (2) info has the older form of the gap FIX.2093 closed for stat (CharLines.cpp:735): a line inside its effects list can still drop tracked wounds. Done when a library test holds both cases. FIX.2093 has no own test for a fight line, a disconnect or a listed wound; add them with it.

## Decisions and evidence

2026-12-29, Bugfixing: indemma-libs fix/2120-ended-effects-1228 @ 14687a19954630eb0683927ec0f6ee9a874b26c0. Review 151 LAND. 39 of 40 library tests, only ProtocolVocab red as on main; together with FIX.2195 the same. New tests red on the earlier version. Not seen live. Rest: FIX.2281 (pager pause). Spec wording for the game repository: storage/topics/bugfixing-1224b/2120-findings.md, goes with the next no-bake collection.

## Decisions and evidence

29 Dec: the wording for the protocol document is in fix/bugfixing-nobake-1229n (next no-bake branch); the cure itself is the library branch fix/2120-ended-effects-1228 @ 14687a1995.

## Decisions and evidence

29 Dec: independent reviews 162, 164 and 165: LAND for the one library branch indemma-libs fix/quiet-rest-1229 @ 0a6c00395f4257df67547957c45dc54a4df58cc0 (library main 59e58cf merged, suite 41 of 41, storage/rented/results/main-1229-165727-3234626). Live check ordered from Live testing (f2b3fbf8ccd2, ae92c168b4ea).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
