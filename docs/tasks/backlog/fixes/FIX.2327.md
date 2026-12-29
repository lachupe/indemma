---
id: "FIX.2327"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Check lids open and restore across Fornost rooms and houses including Minas"}
topic_plan: "self"
fast_check: "Check every roof cluster and its room membership"
deep_check: "Godot map cutaway sweep"
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
landed: "e6f93c45e054 2026-12-29"
landed_work: "4fac1a4f8bb0"
review: {"reviewer": "reviewlids29", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "e6f93c45e054", "verdict": "land", "check": ["fornost_lids_smoke"], "measured": "Upper room 17855 follows the garrison crown. All legend house members reach fallback cutaways.", "remaining": "Check the rendered lids before release and again after the combined bake.", "source": "storage/fornost-castle29/review-lids1.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851", "landed": "e6f93c45e054 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2327 — Fornost — verify roof cutaways across new houses and rooms including Minas
## Goal and scope

Request: “Ok, reshape Minas Brethil properly and check lids unpacking in all the new rooms and houses in Fornost as well. Fix issues as you go, work in parallel.” “And prepare your work for handing over, we need this in the coming release”
Outcome: identify missing coverings and check cutaways on entry and exit.
Depends on: MAPEDIT.1637
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Check the opening and restoration of lids across Fornost houses and rooms including Minas.
- Preserve intentionally open streets, wall walks and outdoor courtyards.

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

## Independent review 2026-12-29 · e6f93c45e054 · reviewlids29

- reviewer: reviewlids29
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: e6f93c45e054
- verdict: land
- check: fornost_lids_smoke
- measured: Upper room 17855 follows the garrison crown. All legend house members reach fallback cutaways.
- remaining: Check the rendered lids before release and again after the combined bake.
- source: storage/fornost-castle29/review-lids1.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
