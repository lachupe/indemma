---
id: "FIX.2221"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"test": "Opening and leaf match current baked ways for every registered outer home."}
topic_plan: "self"
fast_check: "tests.test_outer_crowns"
deep_check: "entrance_models_smoke"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "0bef66d470ec 2026-12-29"
landed_work: "0bef66d470ec"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2221 — Outer kit homes lose their model when a bake changes their way: nothing keeps homes.json in step
## Goal and scope

data/house_kit/outer/homes.json holds a copy of each home's way (opening, leaf kind). tools/house_lab/outer_homes.py writes it by hand; no bake or landing step calls it. When a bake changes the way, the kit home is refused and the old model stands: twice so far (8b424b02c5, FIX.2209). Found by review 119.

## Acceptance

- A drift between homes.json and the baked ways turns a fast Python test red, with leaf_kind and opening compared for all 21 homes (today the compare sits in a test skipped until FIX.2105).
- Better: the bake writes the two values itself, or the client reads them from the way.

## Validation

tests/test_outer_crowns.py, entrance_models_smoke.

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

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
