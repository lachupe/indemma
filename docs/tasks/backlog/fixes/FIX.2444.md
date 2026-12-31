---
id: "FIX.2444"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A malformed complete field raises no script error"}
topic_plan: "self"
fast_check: "net_fuzz_smoke"
deep_check: "net_fuzz_smoke with a longer search by hand"
track: "Bugfixing"
landed: "c6f6974a5cec 2026-12-31"
landed_work: "ce0862e640fb"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "96c9af9449", "verdict": "land", "check": ["protocol_smoke"], "source": "<storage>/topics/bugfixing-1230/review-325.md", "landed": "c6f6974a5cec 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2444 — A skills list with a number for complete raises a script error
## Goal and scope

Found by `net_fuzz_smoke` on 2026-12-30, on main (faf9449d02 with an unrelated branch) and on another branch: the test is red.
`Protocol.cut_short` (`src/runtime/session/protocol.gd:255`) returns `payload.get("complete", true) == false`. A message whose
`complete` is a number compares a float with a bool, which is a script error. Seen with a mutated `MMapper.Char.Skills`
(`src/runtime/session/known_skills.gd:119` and `:136`). The line dates from d63f5da32b (2026-12-22).

Outcome: a `complete` that is not a bool counts as not cut short, without a script error.
Constraints: every caller of `cut_short` goes through the one function; no special case in a caller.

## Acceptance

- `net_fuzz_smoke` is green.
- A list that says `complete: false` is still treated as cut short.

## Validation

`net_fuzz_smoke`, and the smoke that covers a listing cut at the pager.

## Decisions and evidence

Proposed: read the field as a Variant and return true only for a bool that is false.

## Handoff / resume

Updated: 2026-12-30
Next action: fix, one line and its test

## Independent review 2026-12-30 · c6f6974a5cec · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-30
- sha: c6f6974a5cec
- verdict: land
- check: protocol_smoke
- source: <storage>/topics/bugfixing-1230/review-317.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 96c9af9449 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 96c9af9449
- verdict: land
- check: protocol_smoke
- source: <storage>/topics/bugfixing-1230/review-325.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
