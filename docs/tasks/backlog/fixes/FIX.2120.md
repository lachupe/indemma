---
id: "FIX.2120"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "An ended effect goes after a foreign line behind stat; a line inside info drops no wound"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/2120-ended-effects-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/2120-ended-effects-1228", "started": "2026-12-28T10:05:11Z"}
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

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## What the review found

From the review of indemma-libs land/libs-joint-1227b (<storage>/readings/libs-joint-1227/review.md), traced in the code, not seen live. (1) A foreign line directly after a whole stat, with no blank line between, marks the stat incomplete, so an effect that ended silently stays shown until the next clean stat. The automatic combat reads of FEAT.838 make this more common. (2) info has the older form of the gap FIX.2093 closed for stat (CharLines.cpp:735): a line inside its effects list can still drop tracked wounds. Done when a library test holds both cases. FIX.2093 has no own test for a fight line, a disconnect or a listed wound; add them with it.
