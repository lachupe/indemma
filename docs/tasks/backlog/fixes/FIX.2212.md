---
id: "FIX.2212"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "the named smokes guard what they guarded and are green"}
topic_plan: "self"
fast_check: "face_rows_smoke, redhorn_pass_smoke, variance_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e5481ec19b9c 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "ba60ed5c717a", "verdict": "land", "check": ["test_far_levels_country.py"], "source": "storage/topics/bugfixing-1224b/review-independent-120.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e5481ec19b9c 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2212 — Map tests left behind by decided changes: face_rows, redhorn_pass, variance (two checks), bridge_deck_crowd
## Goal and scope

1. face_rows_smoke compares 0 faces: since PERF.302 (34b030bf74) the world is prepared only with enough memory; the test must set INDEMMA_PREPARE_WORLD=1. 2. redhorn_pass_smoke wants no floor in any deathtrap, but ADR 0492 draws deathtraps that are no fall by their words (109137, 109138, 109193); its country check uses a property removed by e5d2cf1d83, so the checks after it never run. 3. variance_smoke wants a roof part of the old shape on the wool marquee 117693 (FIX.2158 gave it a cloth roof). 4. variance_smoke compares hedge names without the region ending of FIX.1554. 5. bridge_deck_crowd_smoke passed its checks but ran over 600 s, and headless_world.gd:304 then touches a freed app. plans_late_smoke leaves 82 objects: run it with FIX.2175 first.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- Each test still guards what it guarded: face rows compares all faces; fall deathtraps have no floor and the others do; the marquee's roof is cloth; hedges are the closed variant with the closing mark.
- The redhorn checks after the script error run again, and what they find is reported, not hidden.
- No limit is raised. A check that would have to be loosened goes to the user first.

## Validation

face_rows_smoke, redhorn_pass_smoke, variance_smoke, bridge_deck_crowd_smoke, plans_late_smoke.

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

## Decisions and evidence

28 Dec: face_rows, redhorn, marquee cured on fix/2211-map-tests-1228 @ f769c2d134; plans_late is cured by FIX.2175 (0 objects left). The four hedges are NOT a stale name: they draw their own forest edge models (FEAT.845); the test will demand exactly that model. bridge_deck_crowd is slow under load, split in two with all checks. 2212-findings.md.

## Decisions and evidence

28 Dec: fix/2211-map-tests-1228 @ ba60ed5c71, 8 of 8 green without cache (rented run 1228-212508-3762523, read by the worker); src change read by Bugfixing; with the independent reviewer (review 120). The older leak of 60 objects is FIX.2223.

## Independent review 2026-12-28 · ba60ed5c717a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: ba60ed5c717a
- verdict: land
- check: test_far_levels_country.py
- source: storage/topics/bugfixing-1224b/review-independent-120.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
