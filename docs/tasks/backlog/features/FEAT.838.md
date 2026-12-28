---
id: "FEAT.838"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Three eligible automatic reads in combat then hold with manual input protected"}
topic_plan: "self"
fast_check: "auto_gate_smoke and character_sheet_smoke"
deep_check: "TestCommandRunner and TestCommandFlow"
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "checkpoint"]
landed: "6a6e05e598a9 2026-12-27"
landed_work: "6a6e05e598a9"
review: {"reviewer": "high838", "model": "Codex high", "day": "2026-12-27", "sha": "b79678f3207f", "verdict": "land", "check": ["auto_gate_smoke", "character_sheet_smoke", "indemma-libs:TestCommandRunner"], "source": "storage/readings/indemma-info/high838.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "landed": "6a6e05e598a9 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Independent review 2026-12-27 · b79678f3207f · high838

- reviewer: high838
- model: Codex high
- day: 2026-12-27
- sha: b79678f3207f
- verdict: land
- check: auto_gate_smoke, character_sheet_smoke, indemma-libs:TestCommandRunner
- source: storage/readings/indemma-info/high838.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

### Joint client verification, 27 December

Pushed fix/client-reads-joint-1227 with the reviewed files on release main da3e28cd31. Implementation 560ee1ff4a, ticket trailers only at 6a6e05e598. Diff of all 22 changed files against reviewed b79678f320 is empty. Requires indemma-libs feat/combat-reads @ ffb844cb82ce73e71324a413346bca436e14b894 for quiet version 3 and marker evidence, including e47d874. See storage/readings/indemma-info/ctest838.log (5/5), joint-560ee1ff4a.log (15/15 Godot and 22 Python), joint-python.log (45/45, union of available modules from prior gate and current landing list plus automatic gate contract). No live session. A one-shot XP or stat request refused in a race with input may wait until the next trigger. Command success cannot be inferred. No extra commands sent for checkpoints.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
