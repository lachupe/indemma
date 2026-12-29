---
id: "FIX.2199"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["53fe5bb58e2701269098b7d98a02f278"]
track: "UX & UI track"
verification: {"scenario": "see acceptance"}
topic_plan: "self"
fast_check: "wave4_text_core_smoke, wave4_dialogs_smoke"
deep_check: "landing gate"
implementers: ["005b2e50-c771-5afe-acc0-00004e09fa6d", "UX & UI"]
landed: "9d96f1721bf2 2026-12-28"
landed_work: "45d88ad5db21"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-28", "sha": "45d88ad5db21", "verdict": "land", "check": ["wave4_text_core_smoke", "wave4_dialogs_smoke"], "remaining": "Not tried live; a typed news next followed by another post leaves the count one high until the list reloads.", "source": "storage/topics/ux-ui/review-ui-reports-1228.md", "topic": {}, "recorded_by": "005b2e50-c771-5afe-acc0-00004e09fa6d", "landed": "9d96f1721bf2 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2199 — Check the Global Reader unread count after displaying News posts

## Goal and scope

Trace unread counts after a full post arrives and after switching posts and reopening the reader.

## Acceptance

- Opening one article updates the displayed unread count when the article is read and preserves other unread articles.

## Validation

Capture rooms: 69

## Covers

2026-12-28 · reporter 86c4c606 · Kizdin Crafts (69) · <keep>/finds/request-pictures/53fe5bb58e2701269098b7d98a02f278.webp “it seems news are not marked as read after reading them. could that be?” The Global Reader shows News (7), the Unread filter, post 2803 open and post 2804 still in the list after its text appeared in the log. Check selection versus a server acknowledgement, including refresh. The screenshot alone cannot establish persistence.

## Independent review 2026-12-28 · 45d88ad5db21 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-28
- sha: 45d88ad5db21
- verdict: land
- check: wave4_text_core_smoke, wave4_dialogs_smoke
- remaining: Not tried live; a typed news next followed by another post leaves the count one high until the list reloads.
- source: storage/topics/ux-ui/review-ui-reports-1228.md
- recorded_by: 005b2e50-c771-5afe-acc0-00004e09fa6d

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
