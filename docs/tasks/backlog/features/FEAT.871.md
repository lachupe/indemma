---
id: "FEAT.871"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Only the intended occurrence triggers a rule, including on legacy input"}
topic_plan: "docs/plan/dialog-reads.md"
fast_check: "TestXmlElements and TestLineEngine with repeated text"
deep_check: "TestMumeCore replay with missing and present XML ranges"
implementers: ["8c932278-6290-5937-8caa-55442753f239", "Cockpit tickets"]
landed: "9b124ef845d7 2026-12-28"
landed_work: "9b124ef845d7"
review: {"reviewer": "speech-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "9b124ef845d7", "verdict": "land", "check": ["client_actions_smoke", "indemma-libs:TestLineEngine"], "remaining": "speech only, no room or movement rule; a separate MMapper sends no ranges; a tell wrapped before its quote silences its rule", "source": "<storage>/readings/feat-871/review.md", "topic": {}, "recorded_by": "8c932278-6290-5937-8caa-55442753f239", "landed": "9b124ef845d7 2026-12-28"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FEAT.871 — Use exact XML context in line rules where identical text has different meanings

## Goal and scope

User, 2026-12-28 — “Lets just make sure we produce gmcp for everything in xml?”

Follow FEAT.820 by using the existing XML ranges in a concrete rule where the same text can be speech or game output. Keep the existing protocol.

## Acceptance

- Identify a real false positive and reproduce it. Match the precise occurrence inside speech, a room description or movement, preserving the other occurrences on that line.
- Exercise Unicode, split chunks, watched rooms and missing ranges. Keep older senders usable and never infer XML positions by searching repeated text.
- Record which frontend supplies context. Do not assume the MMapper GUI supplies the same ranges as the embedded core.

## Validation

Use TestXmlElements and TestLineEngine with a repeated phrase, then TestMumeCore replay through the affected rule. Compare with a legacy capture.

## Decisions and evidence

The FEAT.820 review found range production in the shared core and no rule consumer. Start by identifying a rule that benefits before changing behaviour.

## Independent review 2026-12-28 · 9b124ef845d7 · speech-review

- reviewer: speech-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 9b124ef845d7
- verdict: land
- check: client_actions_smoke, indemma-libs:TestLineEngine
- remaining: speech only, no room or movement rule; a separate MMapper sends no ranges; a tell wrapped before its quote silences its rule
- source: <storage>/readings/feat-871/review.md
- recorded_by: 8c932278-6290-5937-8caa-55442753f239

## Note 2026-12-28

Context comes from the embedded core only (Terminal.Output xml); the MMapper GUI sends none and keeps the old behaviour. Decision: ADR 0582. Core-to-rule replay cut at every byte: <storage>/readings/feat-871/end_to_end.txt.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
