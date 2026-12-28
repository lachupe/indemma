---
id: "FIX.2199"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "UX & UI"
requests: ["53fe5bb58e2701269098b7d98a02f278"]
track: "UX & UI track"
verification: {"scenario": "see acceptance"}
topic_plan: "self"
fast_check: "wave4_text_core_smoke, wave4_dialogs_smoke"
deep_check: "landing gate"
implementers: ["005b2e50-c771-5afe-acc0-00004e09fa6d", "UX & UI"]
stage: "in-progress"
branch: "fix/2199-news-unread-1228"
worktree: "mume3d-uxui"
assignment: {"session": "005b2e50-c771-5afe-acc0-00004e09fa6d", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-uxui", "branch": "fix/2199-news-unread-1228", "started": "2026-12-28T18:42:16Z"}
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
