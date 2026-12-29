---
id: "FIX.2237"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A question never goes out while another reply is due, and no window says it asks when nothing is asked"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke"
deep_check: "landing gate"
implementers: ["140bbc14-855d-4f52-bd66-7b31a4632148", "UX & UI"]
landed: "70b0845efe6f 2026-12-29"
landed_work: "228bb1d7da06"
review: {"reviewer": "indemma-reviewer agent (fresh context, read-only)", "model": "inherit", "day": "2026-12-29", "sha": "228bb1d7da", "verdict": "land", "check": ["wave4_dialogs_smoke", "info_window_smoke"], "source": "storage/topics/ux-ui/review-open-tickets-1229.md", "topic": {}, "recorded_by": "140bbc14-855d-4f52-bd66-7b31a4632148", "landed": "70b0845efe6f 2026-12-29"}
closed: "2026-12-29"
---

# FIX.2237 — Lookup windows: three rare ways a question or its Asking line goes wrong
## Goal and scope

Request: left over by the independent review of FEAT.877 on 2026-12-29 (findings A, C and E of its later rounds); no words of the user.
Outcome: a question from the lower right tools is never sent while another reply is due, and "Asking MUME…" never stays once nothing is asked.
Depends on: FEAT.877 landed.
Constraints: ADR 0433 (one lookup window, a background window); the client adds no new reader of MUME's text.

## Acceptance

- Weather closed before its answer and News opened afterwards: the news window does not say that it asks. The same when no reply comes within the 5 seconds of `REPLY_WAIT`.
- Who, a bare prompt, the window closed, Where: `where` is sent only after the Who reply (`SkillIntelState.dismissed` clears the mode today).
- A key bound to the Whois menu entry's own line (`TextDialogs.WHOIS_PROMPT`) waits its turn as the button does.

## Validation

wave4_dialogs_smoke, one case for each line above; landing gate.

## Decisions and evidence

All three were found by reading, none was reproduced. The second and third behave the same on main before FEAT.877.

## Independent review 2026-12-29 · 228bb1d7da · indemma-reviewer agent (fresh context, read-only)

- reviewer: indemma-reviewer agent (fresh context, read-only)
- model: inherit
- day: 2026-12-29
- sha: 228bb1d7da
- verdict: land
- check: wave4_dialogs_smoke, info_window_smoke
- source: storage/topics/ux-ui/review-open-tickets-1229.md
- recorded_by: 140bbc14-855d-4f52-bd66-7b31a4632148
