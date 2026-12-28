---
id: "FIX.2204"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "On a Graceful Bridge shows one roof, that of the bridge"}
topic_plan: "self"
fast_check: "town_sides_smoke"
deep_check: "landing gate and pictures"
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
