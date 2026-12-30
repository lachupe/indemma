---
id: "FIX.2194"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the login window at the name and password step shows whole letters"}
topic_plan: "self"
fast_check: "login_dialog_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2194-login-label-1228"
worktree: "mume3d-bf-2017"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2017", "branch": "fix/2194-login-label-1228", "started": "2026-12-28T16:47:25Z"}
---

# FIX.2194 — Login window: the words 'Account or character name' are cut off at the top
## Goal and scope

Request: the user, 2026-12-28, with a picture of the login window at the name question: "font is broken slightly. Account or character name is cut above".
Outcome: every line of the login window is drawn whole, at every step (name, password, refused, waiting) and window size.
Seen: the upper part of the field label's letters is missing; the line "MUME asks: ..." above it and all other words are whole.
Code: src/runtime/hud/login_dialog.gd (field_label). The dialog sets no clipping itself; the cause is not known yet.

## Acceptance

- The cause is named and shown, not covered with extra space.
- A test red before the cure; other windows with the same cause are counted and cured by the same rule.
- Pictures of the login window at the name and the password step show whole letters.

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

## Decisions and evidence

28 Dec: not reproduced in 27 window sizes and scales (2194-findings.md). Enlarged, the user's picture misses one pixel row at the height of the round letters (t without crossbar); not a control lying over the label. Waits for the user's window size, interface scale and display scale.

## Cause narrowed 2026-12-30

The user: 'That was windows mode, possibly hyprland or wayland resizing the window a bit.' The picture agrees in part: one whole pixel row is missing from the finished picture at the top of the small letters (t without crossbar, n and m without arches, while the tops of A and h are whole), so nothing covers or clips the label. Who drops the row is inferred, not proven: probably the desktop squeezing the window's picture by one row. 27 sizes on the rented machine were whole. No code change. Parked: to be taken up when it shows again, with a screenshot of the whole window and its size. Details: storage/topics/bugfixing-1224b/2194-findings.md.
