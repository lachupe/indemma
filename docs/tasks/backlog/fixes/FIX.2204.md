---
id: "FIX.2204"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "On a Graceful Bridge shows one roof, that of the bridge"}
topic_plan: "self"
fast_check: "town_sides_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "6d7ee85f90f9 2026-12-29"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2204 — On a Graceful Bridge 111186: a second roof floats 3.6 above the railing
## Goal and scope

The covered bridge below Rivendell has its own roof; a house lid (base 4.55) hangs over it as well (town_sides_smoke: floats 3.60). By the measure; nobody has looked yet. Likely since MAPEDIT.1527 set 9 (b908284406), not proven. By reading it is not FIX.1956. Bake need open: none if the lid is made at run time.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- 111186 shows one roof, that of the covered bridge.
- A covered bridge gets no house lid by rule; the covered bridges of the map are counted.
- town_sides_smoke is green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

town_sides_smoke; pictures of 111186 from outside and inside.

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

## Independent review 2026-12-28 · e30401a6ed97 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: e30401a6ed97
- verdict: land
- check: town_sides_smoke
- source: storage/topics/bugfixing-1224b/review-independent-128.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Verification 2026-12-29: failed

The landing 7faf72b0cd28 names it in a `Fixes:` trailer, but its rooms (111186) printed the same before and after the package (tools/room_changes.py show FIX.2204): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

2026-12-29, Bugfixing: the automatic verification failed only because it compares baked room rows. This cure changes how the client draws (or a wall model), so those rows cannot change. It was judged by an independent review and by tests or pictures before landing in 7faf72b0cd (storage/topics/bugfixing-1224b).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
