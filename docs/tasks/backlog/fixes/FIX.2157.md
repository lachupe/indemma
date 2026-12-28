---
id: "FIX.2157"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The 10353 tree and other sampled trees fit their declared classes after decoding. Preserve the authored class limits and unrelated decorations."}
topic_plan: "self"
fast_check: "feature_dressing_smoke"
deep_check: "Check against the shipped map with feature_dressing_smoke and compare the affected rooms against deb2541994."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
landed: "541641d3986b 2026-12-28"
landed_work: "541641d3986b"
review: {"reviewer": "reviewtree", "model": "gpt-6.3-astra", "day": "2026-12-28", "sha": "541641d3986b", "verdict": "land", "check": ["dressing_rows_smoke", "feature_dressing_smoke"], "remaining": "Rerun feature_dressing_smoke on regenerated room tiles before closing.", "source": "storage/topics/alpha-checks-1228/review2157.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "541641d3986b 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2157 — Lone tree in 10353 exceeds its height class in feature_dressing_smoke
## Goal and scope

Keep lone tree heights within their growth class through placement and storage.

The user asked on 28 December “Go on, fix all 3, parallel workers. Align with the bake and bug fixing sessions so we don't duplicate the work. Implement and land them. Still no tests or bakes on arch.”

Relevant code and evidence come from FeatureDressing and DressingRows.

## Acceptance

- The 10353 tree and other sampled trees fit their declared classes after decoding. Preserve the authored class limits and unrelated decorations.
- Retain the regression check and cover both valid and invalid input where applicable.

## Validation

Run feature_dressing_smoke on the rented machine. Compare with the failure on deb2541994. Recheck against the new world after any required bake.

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

## Reproduction and acceptance

Rented host, baked main deb2541994, 28 December. Logs in storage/rented/results/main-1228-091543-134399/tests. User asked “What about those 3 failing checks, have they been addressed?” Coordinator fbddba362437 requested separate tracking after nb4. Confirm against room evidence before changing behaviour. feature_dressing_smoke has one failure in 336 checks. The measured lone tree in 10353 is 7.66 against 3.0 to 7.5. Trace the chosen tree, scale and NatureKit height against the room class. Keep other size classes intact and rerun feature_dressing_smoke. Earlier boulder and scree errors no longer appeared. This tree failure was absent from the older run, which sampled different data.

## Independent review 2026-12-28 · 541641d3986b · reviewtree

- reviewer: reviewtree
- model: gpt-6.3-astra
- day: 2026-12-28
- sha: 541641d3986b
- verdict: land
- check: dressing_rows_smoke, feature_dressing_smoke
- remaining: Rerun feature_dressing_smoke on regenerated room tiles before closing.
- source: storage/topics/alpha-checks-1228/review2157.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
