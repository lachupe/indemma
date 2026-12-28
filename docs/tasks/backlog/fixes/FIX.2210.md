---
id: "FIX.2210"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "the paving runs on through the framed doorways"}
topic_plan: "self"
fast_check: "room_materials_smoke"
deep_check: "landing gate"
---

# FIX.2210 — Five framed doorways, most in the Grey Havens, where the paving does not run on
## Goal and scope

room_materials_smoke: 6 passed over, limit 3 (1699-1616 counted from both ends, 2463-2432, 2478-2479, 110637-110562, 1685-1686). Guess: the new widths and paving of MAPEDIT.1579 (065f082920). The limit rests on a decision of the user and stays.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- The cause is shown by comparing before and after MAPEDIT.1579.
- The paving runs on through these doorways, or each one that stays is named with its reason.
- room_materials_smoke is green with its limit of 3.

## Validation

room_materials_smoke; pictures of 1616 and 110562.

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
