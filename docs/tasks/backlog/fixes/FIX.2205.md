---
id: "FIX.2205"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "Rock Face stands outside where the user put it"}
topic_plan: "self"
fast_check: "hand_lines_fresh_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close all this tickets", "day": "2026-12-29", "source": "Hardening session, answering the list of six", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# FIX.2205 — Rock Face 7972 is drawn as part of the Stone Hallway; the place the user gave it no longer applies
## Goal and scope

hand_lines_fresh_smoke: the user's line of 2026-10-08, one cell west for Rock Face (data/overlays/layout_hand.json, mume:1264144), is dead: the room is in space:stone-hallway since found.json was refreshed for nb1300 (29316dff7c, 25 Dec). Before, the space held 7973-7979 with its mouth at 7972 north; now it holds 7972 too and its mouth stands at 17782 Broken Forest north. readings_places_smoke is red over 7973 of the same space (likely the same cause). Which rule or data made the space grow is NOT traced yet. Needs a bake.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- The cause in the finding rules is named, and other spaces that took in an open room outside at the same refresh are listed.
- 7972 stands outside where the user put it, and the cave mouth is at the Rock Face again.
- The hidden way at Broken Forest is given away nowhere.
- hand_lines_fresh_smoke and readings_places_smoke are green after the bake. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

hand_lines_fresh_smoke, readings_places_smoke; a picture of 7972 after the bake.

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

28 Dec, cause: the refresh of the sky readings (913345397d, FIX.1664, 24 Dec, the user's answer B: let the regeneration erase four sky readings) took 'underground' off 7973 Cold Entryway. So the hallway is no longer a cave but a rule for closed rooms takes 7972 to 7979, the Rock Face with them. That contradicts the user's word of 8 Oct: 'Rock Face (7972) one cell west'. Dry runs: A, give 7973 its underground sky again: only this place changes, 7972 stands outside. B, change the rule: 47 other places change, dropped. Recommendation A, asked of the user because it takes back one of the four rooms of 24 Dec. Then: found refresh and a bake. storage/topics/bugfixing-1224b/2205-findings.md.

## Note 2026-12-29

Closed on the user's word, 2026-12-29, unchanged: Rock Face 7972 stays part of the Stone Hallway; his placing of 8 October no longer applies.

## Closed by the user, 2026-12-29

> Close all this tickets

Source: Hardening session, answering the list of six. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.
