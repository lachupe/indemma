---
id: "FIX.2567"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2567 — The label under the pointer says Tree over open ground: it tests the box of the whole crown
## Goal and scope

Request: "On a screen - there is no tree" (the user, 2027-01-02, with a picture of the label "Tree" over open ground)
Outcome: The label names a tree when the pointer is on its trunk, not anywhere inside the box of its crown. Seen from above, where crowns open, only the lowest 3 m count. Things that are not drawn are not named.
Depends on: none
Constraints: Labels of everything else keep their box.

Fact and owner: none new

## Acceptance

- Open ground beside a trunk gives no "Tree" label; the trunk does.
- A hidden prop gives no label.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

PropTooltip.pick() tested the screen rectangle of the whole extent, crown included, and never whether the prop is drawn. Room: Narrow Track, server id 12275429, whose words have old willows leaning over it.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
