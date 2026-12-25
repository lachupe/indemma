---
id: "FEAT.713"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "The page holds recent and unread threads, lists every thread once and finds the rest by search"}
topic_plan: "self"
fast_check: "tests/test_status_page.py"
deep_check: "tests/test_status_priority.py, test_status_topic.py, test_status_board.py, test_status_accept.py, test_status_messages.py"
implementers: ["Orga", "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"]
landed: "071d3a53379c 2026-12-22"
prove_by: "test_status_accept.py,test_status_board.py,test_status_messages.py,test_status_page.py,test_status_priority.py,test_status_topic.py"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.713 — Status page: short texts, a light page and a calm layout
## Goal and scope

Request: the user, 2026-12-21: "review the status board code, UI & UX, layout. Shorten the texts, make it more habitable."
Outcome: a page that opens fast, puts what waits on the user first and shows short lines that open for the rest. The worker
and dispatch code stays as it is.
Constraints: ADR 0345 (acceptance and messages on the page), ADR 0366 (the board is the channel), ADR 0399 (workers off).

Fact and owner: none, tools only

## Acceptance

- The page holds the 15 latest conversations and every one with an unread message. All others are found by paging or search.
- Every conversation is listed once across the page, the topic reports and the older list.
- What waits on the user comes first; sessions, topics, blockers and tickets in work take one or two lines and open for more.
- Questions can be answered, messages replied to and requests marked handled from the page.
- A typed search and the loaded list survive the refresh.

## Validation

tests/test_status_page.py, test_status_priority.py, test_status_topic.py, test_status_board.py, test_status_accept.py and
test_status_messages.py. A browser run on live data for paging, search, refresh and reply.

## Decisions and evidence

Measured on live data 2026-12-21: 16.0 MB before, about 2.1 MB after. 13.8 MB of the old page were 8,700 messages with a
reply form each. First review by a fresh Claude context at 0668c80fa6: hold, 13 findings; all fixed but the one kept below.
Kept: a blocker whose follow-up is blocked cannot be handed on again while that request is open (existing rule).

## Handoff / resume

Updated: 2026-12-21 CET
Commit: branch feat/status-page-calm-1221
Implemented: page, message search, manual
Validation: all board tests pass; second review pending
Next action: review, then PLEASE LAND (no bake); restart the board service after landing
Blockers / unverified: none

## Review and proof 2026-12-21

Second review by a fresh Claude context at c9376dda96: LAND. Its finding on Mark read is fixed at 071d3a5337 with a test. Browser run on live data (headless Chrome, before 071d3a5337): older list 52, after more 84, search FIX.1212 8 results, list and search kept after a refresh and after a whole-page replacement, Reply opens the form. Gate quick_gate --landing passed at 071d3a5337, 16 Python modules, no Godot tests.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
