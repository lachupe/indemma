---
id: "FIX.2382"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "A card with no place on screen closes when the camera moves"}
topic_plan: "self"
fast_check: "thing_card_smoke"
deep_check: "landing gate"
---

# FIX.2382 — thing_card: no check that a card opened with the mark closes when its subject has no place on screen
## Goal and scope

Request: Hardening's review of 2026-12-30, item 3: the rule in stale() has no check.
Outcome: A check holds the rule that a card without a place on screen closes when the camera moves.

## Acceptance

- The new check is red when the rule is taken out and green with it.

## Validation

thing_card_smoke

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

## Found 2026-12-30

The rule is in stale() (6d42ecf1b6), but taking '_stood.has_area()' out keeps every smoke green. Add to thing_card_smoke: open by the mark on a thing with no drawn model or pile, turn the camera, expect it closed. Review: storage/tmp/hardening/review-1230-c.md, item 3.
