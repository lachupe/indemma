---
id: "FIX.2102"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "log_blank_lines_smoke: a wrapped tell is one line in the drawer and the comms tab"}
topic_plan: "self"
fast_check: "tests/log_blank_lines_smoke.gd"
deep_check: "landing gate"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
landed: "0f058cc62adf 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "2f496a981f06", "verdict": "land", "check": ["log_blank_lines_smoke"], "remaining": "Non-blocking nit: blank row codes += row.replace(\" \",\"\").replace(\"\\t\",\"\") retains non-space ctrl bytes (<=32) and lone trailing ESC (strip swallows joining space); optional extra smoke checks for say/blank-row colour change/floating bbcode; await joint-evening-1227 result", "source": "<storage>/reviews-1227/review-fix-2102.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "0f058cc62adf 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Non-blocking nit: blank row codes += row.replace(\" \",\"\").replace(\"\\t\",\"\") retains non-space ctrl bytes (<=32) and lone trailing ESC (strip swallows joining space); optional extra smoke checks for say/blank-row colour change/floating bbcode; await joint-evening-1227 result; a review of what landed (it judged 2f496a981f06, the work is 0f058cc62adf); camera unclear: the text of FIX.2102 names FIX.1968; say whose request it is with task_index.py set FIX.2102 --request=ID, or --drop-request=ID --note=WHY where it is only quoted"
track: "Bugfixing"
---

# FIX.2102 — A wrapped tell or say stands as two rows in Communications; it should be one line as in the Log
## Goal and scope

Request: the user on FIX.1968, 2026-12-26: "output of gandalfs says is broken in several lines in log", and 2026-12-27 as the session "Live session bugs" relays it: "Then it should stay one line, without extra line anywhere".
Now: the Log joins a wrapped message (FIX.1968, indemma-libs b80974a). Communications (the drawer and the console's comms tab) takes the raw text of the XML element, with MUME's line ends in it.
Outcome: one line there too: the rows joined by one blank, colours kept. The full Transcript keeps the terminal's own rows.

Fact and owner: src/runtime/session/comms_feed.gd (every place that reads the text of a message, from the XML element and from the channel package)

## Acceptance

- A tell or say of two rows, of three rows and with a blank row inside is one line in the drawer and the comms tab, words joined by one blank, colours and speaker link kept.
- The rows are joined in one function that all readers in comms_feed.gd use.
- The same message heard from two sources still counts as one.

## Validation

- check: log_blank_lines_smoke

## Decisions and evidence

- Seen by the smoke of FIX.2079 (test/wrapped-log-line-1227): "...at the bridge\nbefore the sun is down'".

## Handoff / resume

Next action: Sonnet worker, branch fix/comms-one-line-1227 from origin/integration/client-fixes-1227, which holds the newest comms_feed.gd.

## Handover 2026-12-27

Built, not tested: fix/comms-one-line-1227b @ 2f496a981f (one commit on integration/client-fixes-1227b @ a9914bfecd). Ignore fix/comms-one-line-1227: it stands on the old joint branch, whose history holds players' names. Left: log_blank_lines_smoke and the comms smokes on the rented machine, a check that the new case was red before, one independent review, the landing gate.

## Independent review 2026-12-27 · 2f496a981f06 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 2f496a981f06
- verdict: land
- check: log_blank_lines_smoke
- remaining: Non-blocking nit: blank row codes += row.replace(" ","").replace("\t","") retains non-space ctrl bytes (<=32) and lone trailing ESC (strip swallows joining space); optional extra smoke checks for say/blank-row colour change/floating bbcode; await joint-evening-1227 result
- source: <storage>/reviews-1227/review-fix-2102.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
