---
id: "FEAT.877"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI"
track: "UX & UI track"
verification: {"scenario": "Where pressed while Who is awaited is asked once Who is answered; no control of these windows is a bare sign"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke, info_window_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-29", "sha": "e09b6b9665e0", "verdict": "land", "check": ["wave4_dialogs_smoke", "last_teller_smoke", "test_static_lambda_connect.py"], "source": "storage/topics/ux-ui/review-corner-1228.md", "topic": {}, "recorded_by": "005b2e50-c771-5afe-acc0-00004e09fa6d"}
implementers: ["005b2e50-c771-5afe-acc0-00004e09fa6d", "UX & UI", "session of the topic lead"]
stage: "handed-over"
branch: "feat/corner-tools-1228@d591b300a5"
worktree: "mume3d-uxui"
stage_note: "Gate --landing PASSED at d591b300a5 (9 of 9 smokes, 12 python modules). Independent review: two HOLDs met, LAND at e09b6b9665; the one commit after it adds an await to wave4_dialogs_smoke. Leftovers: FIX.2237. Pictures of the new look still queued; not tried live."
assignment: {"session": "005b2e50-c771-5afe-acc0-00004e09fa6d", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-uxui", "branch": "feat/corner-tools-1228@d591b300a5", "started": "2026-12-28T23:15:13Z"}
---

# FEAT.877 — Lower right tools and their windows: questions wait their turn, plain names, no dead buttons
## Goal and scope

Request: the user, 2026-12-28, UX&UI session: "Second priority, help out with tools in the right lower corner. Help with dialogs there. Review UI and UX"
Outcome: the tools of `SideColumn` and the windows they open (lookup window, news window, communications) answer every press and explain themselves. Communications and the lookup window stay separate (the user, FEAT.832).

## Acceptance

- A question (Who, Where, Whois, Quests, Achievements, Weather) pressed while another reply is awaited is sent once that reply ends; closing its window or pressing another tab takes it back.
- A page that waits for MUME says so and its button cannot be pressed meanwhile.
- No control of these windows is a bare sign: scout directions are words, `-v` has a name, no scroll buttons stand beside text that scrolls.
- The lookup window is titled for its open tab.

## Validation

`wave4_dialogs_smoke`, `info_window_smoke`, `architecture_smoke`. The look: pictures of each tool's window at 1920 x 1163 and 1280 x 800, shown to the user.

## Scope

The user, 2026-12-28: "Second priority, help out with tools in the right lower corner. Help with dialogs there. Review UI and UX". First slice, found by reading the code: (1) a question pressed while another reply is awaited was refused and its window stood empty; it now waits its turn; (2) the page says that it asks; (3) the window is titled for its tab, not Field Intel, and the reader News, help & maps; (4) scout directions in words, no scroll buttons beside text that scrolls, -v named; (5) an unanswered tab asks when pressed. Open: the review with pictures.

## Note 2026-12-28

Slice 2 on feat/corner-tools-1228 @ 3b37738b6f: own group's tabs only, one name box for Whois, Comms holds the reader's place on wheel and scroll bar, unread notice below the group frames and gone when News opens, dots on cut rows, plainer words. Ten affected smokes passed (nine at 787824fee6, comms_look_smoke at 3b37738b6f). Open: new-look pictures (probe/uxui-corner-after-1228 queued), landing gate, independent review, and the user's answer on the lookup window's place (ADR 0433): beside the column like Comms, or between Log and stats.

## Independent review 2026-12-29 · e09b6b9665e0 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-29
- sha: e09b6b9665e0
- verdict: land
- check: wave4_dialogs_smoke, last_teller_smoke, test_static_lambda_connect.py
- remaining: Not tried live. The news window can still say it asks when Weather is closed unanswered and News opened; a bare prompt then closing the window lets the next question go at once; a key bound to the Whois entry does not wait. The commit after the judged one adds one await in the smoke.
- source: storage/topics/ux-ui/review-corner-1228.md
- recorded_by: 005b2e50-c771-5afe-acc0-00004e09fa6d

## Independent review 2026-12-29 · e09b6b9665e0 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-29
- sha: e09b6b9665e0
- verdict: land
- check: wave4_dialogs_smoke, last_teller_smoke, test_static_lambda_connect.py
- source: storage/topics/ux-ui/review-corner-1228.md
- recorded_by: 005b2e50-c771-5afe-acc0-00004e09fa6d

## Note 2026-12-29

Pictures of the new look (probe/uxui-corner-after-1228 @ 27b3096e45, before the review's fixes) looked at beside the old look and sent to the user on 2026-12-29: titles, one row of tabs, the Asking line, dots on cut rows, the unread notice clear of the group frame. Left: the Whois name box still covers part of its window's title. Asked the user with a drawn picture: lookup window beside the column (recommended) or where ADR 0433 puts it.

## Note 2026-12-29

Correction: the pictures could not be sent to the user from this session; they lie in storage/topics/ux-ui/corner-1229 and the user was given the path.
