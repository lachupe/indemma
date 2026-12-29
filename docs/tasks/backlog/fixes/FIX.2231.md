---
id: "FIX.2231"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "From the map no dark panel stands above or beside a cave's way into another space, and from inside the way is dark"}
topic_plan: "self"
fast_check: "face_opening_smoke"
deep_check: "landing gate"
---

# FIX.2231 — A large square dark panel stands above the cave at some ways into another space (797, 3146, 18774, 113335)
## Goal and scope

Request: seen by the Bugfixing session, 2026-12-28, on pictures of FIX.1985.
Outcome: the dark panel behind a cave shell's way into another space never shows past the shell from the map camera.
Seen from a high orbit at 797, 3146, 18774 and 113335. By the code 11 underground rooms have such a panel on main: 797, 3146, 3167, 11696, 14675,
17658, 18157, 18381, 18774, 111353, 113335 (`shell_blind`, neither pulled nor cut). No picture of main itself.
FIX.1985 cuts the panels of built rooms to their opening in opening_dark.gdshader (`cut`); the same cut may serve here.

## Acceptance

- At the 11 rooms no panel stands past the shell from the map camera, and the way still looks dark from inside.

## Validation

A smoke that counts panel corners outside the shell's outline, red before.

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
