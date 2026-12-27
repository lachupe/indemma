---
id: "FEAT.838"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Three eligible automatic reads in combat then hold with manual input protected"}
topic_plan: "self"
fast_check: "auto_gate_smoke and character_sheet_smoke"
deep_check: "TestCommandRunner and TestCommandFlow"
---

# FEAT.838 — Allow three automatic combat reads in a burst while protecting player input
## Goal and scope

User, 27 December

> Ok, this lifts my ban for running info during combar. And stat and score and alias
>
> Just make sure not to run lets say more then 3 at once.
>
> Yes, we can add handling for instant commands and use them as we need anytime. List the bad from pk and combat situations for them.
>
> I guess you can use about the same way cockpit does it.
> Use smart info with markers, get stat and score and xp if needed etc - look whatwe need

## Acceptance

- Allow existing automatic marked info, info, stat and exact level query during combat. At most three in five seconds across the core. One at a time. Preserve input and pager checks.
- Old cores keep their old gates. Preserve manual commands. No new polling.

## Validation

auto_gate_smoke, character_sheet_smoke, quiet_read_smoke, session_gate_smoke and C++ TestCommandRunner, TestCommandList, TestCommandFlow and frontend fixtures.

## Decisions and evidence

Supersedes FIX.714 only for approved reads. MUME news 2693 lists info, stat and alias but not score. Use the marked sheet for score vitals. Manual aliases stay visible. No automatic alias reader exists. The existing XP request runs on entry or changes. Read-only exceptions exclude alias edits, settings and arbitrary formats. The rolling five seconds is an implementation choice, independent of server heartbeat timing.

## Handoff / resume

Client and shared core under review.
