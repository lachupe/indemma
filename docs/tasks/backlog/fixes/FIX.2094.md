---
id: "FIX.2094"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Only a stat with bonuses completes a stat wait. Tied observations follow arrival order. Unrelated scores leave wounds and bonus ages intact."}
topic_plan: "self"
fast_check: "status_line_smoke, char_sheet_smoke, effect_bubbles_smoke"
deep_check: "combined client landing gate"
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "Codex"]
landed: "461ae28dc933 2026-12-27"
review: {"reviewer": "secondclient", "model": "Codex high", "day": "2026-12-27", "sha": "2763b6a8bd5d", "verdict": "land", "check": ["char_sheet_smoke", "status_line_smoke", "effect_bubbles_smoke"], "source": "<storage>/readings/indemma-info/secondclient.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "landed": "461ae28dc933 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2094 — Match stat acknowledgements and break sheet timestamp ties
## Goal and scope

Request from the player on 27 December, quoted below. Related work includes FEAT.816.

## Acceptance

- Only a stat with bonuses completes a stat wait. Tied observations follow arrival order. Unrelated scores leave wounds and bonus ages intact.

## Validation

status_line_smoke, char_sheet_smoke, effect_bubbles_smoke

## Decisions and evidence

The FIX.2066 log showed nearly nine minutes between movement counts. The last condition is an estimate when a count expires. Keep the existing automatic command gate and never send a command on behalf of another group member.

## Handoff / resume

fix/avatar-vitals-2091 @ 2763b6a8bd5d. Two reviews LAND. Rented gate 82/82 and 32 Python modules passed. Board request 0a85299acd84. Live verification remains outstanding.

## Note 2026-12-27

User “Ok, i observed stale hp in avatar window and the same actually got my group mate - him moves i think also stays alwas full in his avatar window.” “Please, get on this recommented topics. Ths seems critical” “May be align with laptop sessions!” Follow-up to FIX.2066, confirmed by its owner on board 2e4f98c2fdb8. Client batch includes joint 6bd7f906d4, FEAT.816/817 and its dependency FEAT.819/820 with FIX.2093 in indemma-libs. Cover partial reports, recovery, timing and interruption without a live character.

## Independent review 2026-12-27 · 28c188b11e7b · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: 28c188b11e7b
- verdict: land
- check: char_sheet_smoke, status_line_smoke, effect_bubbles_smoke
- source: <storage>/readings/indemma-info/secondclient.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · 2763b6a8bd5d · secondclient

- reviewer: secondclient
- model: Codex high
- day: 2026-12-27
- sha: 2763b6a8bd5d
- verdict: land
- check: char_sheet_smoke, status_line_smoke, effect_bubbles_smoke
- source: <storage>/readings/indemma-info/secondclient.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
