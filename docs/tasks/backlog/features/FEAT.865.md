---
id: "FEAT.865"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"live": "The consent page names every kind sent (requests, pictures, bug tickets, learned items, exits and mobs, run reports), what stays on the machine, where"}
topic_plan: "self"
fast_check: "data_program, finds_share, collector, live_capture and top strip smokes"
deep_check: "the pages and both menus looked at in pictures, before and after consent"
implementers: ["Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
landed: "6b45927ce4d8 2026-12-28"
review: {"reviewer": "indemma-reviewer (sharing-1228)", "model": "opus", "day": "2026-12-28", "sha": "26eec82746e0", "verdict": "land", "check": ["finds_share_smoke", "collector_smoke", "live_capture_smoke", "client_effects_smoke"], "source": "<storage>/topics/sharing-1228/review-865-866-867.md", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "landed": "6b45927ce4d8 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.865 — Data consent: one page that says what is collected, how, where it goes and who can read it, with examples; no consent, no capture and no auto-examine; both icons open a menu
## Goal and scope

Request: The user, 2026-12-28 (session Improvement): "We need a full review of what we collect, how we collect it and where do we send it. Explain it properly, properly in consent with examples" and "review both capture icon and automatic actions the look and examine mobs. Review both drop down buttons. No consent given, no capture. If consent given, the icons offer a drop down on a click: On/off, -------, detailed selection".
Outcome: The consent text matches what the code and the project do, with an example of each kind; the record dot and the auto-examine eye are off and ask for consent until it is given, then a left click opens On/Off, a line, and the detailed selection.
Depends on: FEAT.281 (data program), FEAT.417, FEAT.421, FEAT.462
Constraints: ADR 0175, ADR 0183, ADR 0250, ADR 0438; the collector never looks at players nor along hidden exits; a pass phrase is never written.

Fact and owner: data program and its words: data_program_dialog.gd, finds_share.gd; new: capture consent

## Acceptance

- The consent page names every kind sent (requests, pictures, bug tickets, learned items, exits and mobs, run reports), what stays on the machine, where it goes, how long it is kept and that tickets are published, each with a short example.
- Without consent nothing is captured to disk and no automatic look or examine is sent; existing players are asked once.
- With consent a click on either icon opens a menu: On/Off, a separator, then the detailed selection. The capture menu has its own selection, which does not exist today.
- Auto-examine also stops while an enemy player is in the room, not only once a fight has begun.
- Opting out also drops what waits in the outbox, and says how to have sent data deleted.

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

## Independent review 2026-12-28 · 26eec82746e0 · indemma-reviewer (sharing-1228)

- reviewer: indemma-reviewer (sharing-1228)
- model: opus
- day: 2026-12-28
- sha: 26eec82746e0
- verdict: land
- check: finds_share_smoke, collector_smoke, live_capture_smoke, client_effects_smoke
- source: <storage>/topics/sharing-1228/review-865-866-867.md
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
