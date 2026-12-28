---
id: "FEAT.847"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.847 — Bring the first-run wizard in line with the game: texts, keys, aliases, clicks and pictures
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Request 2026-12-28

Request: the user, 2026-12-28 (exact words): "We did not update the wizard though! Please, take a quick look at texts, bindings mentioned, alises etc. Check if things are still aligned. For example clicks and screenshots. Do this likely after most things of today land" Scope: the first-run guide (`data/guide/pages.json`, pictures `assets/guide/*.webp`, made by `tools/guide_render.py`). Check every text, key, `#` command and alias against the shipped `data/config/system/keys.txt` and the code on main; renew every picture that shows something old. Start after the landings of 2026-12-28, on one main commit. Seen on a first read of the pages, 2026-12-28 (against the branches of FEAT.797, 798, 801, not yet on main): - `click_on_anyone`: words changed by FEAT.797, the picture still shows the old clicks. - `the_action_panel`: names Close, Lock and Flee; the bar offers Open, Unlock, Pick, Call or Say open at a shut door, and Rescue and Escape in a fight. - No page names the toolbox column (Who, Where, Whois, Comms, Maps, Weather ...; FEAT.801, FEAT.832). - To check: the stat corner and own status card (FEAT.812, FIX.2123), "Loot lies on the ground to be clicked" against the picture's "click loot to pick it up", group cards.
