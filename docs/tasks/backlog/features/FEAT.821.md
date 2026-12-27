---
id: "FEAT.821"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "No marker is treated as proof of command success and combat stays gated absent approval"}
topic_plan: "self"
fast_check: "Model heartbeat capacity, rejected commands, delayed actions and queue clear"
deep_check: "Compare recorded timing with MUME instant command limits and controlled live evidence before changing combat policy"
review: {"reviewer": "high821", "model": "Codex high", "day": "2026-12-27", "sha": "728370744c20", "verdict": "land", "check": ["test_queue_checkpoints.py", "indemma-libs:TestCommandRunner"], "source": "storage/readings/indemma-info/high821.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "checkpoint"]
stage: "handed-over"
branch: "fix/client-reads-joint-1227@6a6e05e598a9a7f305363ae7a9480e555a30fbdb"
worktree: "mume3d-reads-joint"
stage_note: "On r050e. Gate PASSED in 67 s, 15/15, plus 45 Python modules. Requires indemma-libs feat/combat-reads @ ffb844cb82ce73e71324a413346bca436e14b894 for quiet v3 and marker evidence, 5/5 CTests. Marker timing live follow-up remains."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-reads-joint", "branch": "fix/client-reads-joint-1227@6a6e05e598a9a7f305363ae7a9480e555a30fbdb", "started": "2026-12-27T20:52:32Z"}
---

# FEAT.821 — Evaluate queue checkpoints and instant info timing before combat exceptions

## Goal and scope

User, 2026-12-27

> We need to check if info command takes command cycles. May be it does not and then the ban may be lifted. (VERY MPORTANT)

Assess a sparse queue checkpoint requested by the user after ten commands and before further input. Keep FIX.714 until a decision on combat.

## Acceptance

- Compare zero through five preceding instant commands with a following normal action. Measure latency using server responses rather than prompts. Test casts, failed commands, user aliases, interrupted commands, disconnect, pager and queue clears.
- Mark only progress through the transmitted prefix. Never infer success or animation completion. Avoid injecting a marker into the editor, paging, combat or password input. Only use live character with user present and advance notice.

## Validation

CommandRunner and SessionGate. Exercise TestCommandFlow and TestCommandRunner with recorded sequences. See checks above.

## Decisions and evidence

MUME news 2693 allows up to four instant commands ahead of any command in a heartbeat. WebCockpit stage 77 lines 911–931 measured four info plus look in one heartbeat, info after four looks in the fifth. Their combat experiment checked output shape, not saturation. https://ewww.mume.org/news/game/2693.php [Measurements](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/docs/stages/77-character-pane.md#L911)

## Handoff / resume

Source comparison and refinement, 2026-12-27.

## Evidence from refinement, 2026-12-27

User “send 10 commands, send one requesting marker, send more commands. As soon as marker returned you know your previous command was executed.”

The prefix is what crossed the core's send boundary before the marker. In ADR 0520's CommandList use send order, not button order. Exclude dropped, cancelled and still-held entries. Mark an unresolved earlier entry as passed with result unknown. Keep costly actions unclear without their own confirmation and never repeat them. A read outside the batch cannot establish a mid-batch boundary because quiet reads wait for idle. Use a distinct core checkpoint if approved. Reuse an existing marked read opportunistically for a trailing boundary. No synthetic command per item.

MUME news 2693 lists info, change, stat, sneak, alias and label as instant. A simulation of its four-instant prefix plus one command rule matches the five ordinary burst examples in WebCockpit stage 77. With 0–3 preceding instant commands a marker leaves the next ordinary action in pulse one. With four it moves the next action to pulse two. This is a modeled counterexample, not a live benchmark. Mood bonuses can lag. Waits, clear, edits and loss of connection invalidate inference. Our core asks for pretype on. WebCockpit saw one prompt for a five-command pulse. Compare with our setting before mapping prompts to sends.

[Prompt options](https://mume.org/help/prompt) and [combat data](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/docs/decisions/0166-character-card-poll-and-clicks.md#L1550). No combat exception approved.

### Offline checkpoint exercise, 27 December

Ran storage/readings/indemma-info/checkpoint_model.py on arch. Section 38.2 supplies the read ID and sender. Observe the first live sent transition for that ID, exclude attach replay and repeated busy updates, and consume the snapshot once only on a complete matching parsed sheet (CommandRunner.cpp 792–820). Record progress only. The model excludes held/dropped/refused lines and later sends, ignores foreign and invalid replies, and invalidates on clear, disconnect, pager, edits and interruption. This models invalidation, not live cast behavior. Four preceding instants still shift an ordinary action by a pulse in the model. The recorded 12:51 session has 12 Input.Reply records but no Command.State events, so it cannot validate this inference. No new traffic or combat exception. Next capture requires both streams on a commandState-capable core.


### Implementation and later combat decision

User “Ok, go on with 2. Can we use the info markers we send anyway to see where MUME is in our command queue?” Existing marked replies now provide ordinal evidence in indemma-libs feat/info-checkpoints-821 e47d874. See client tools/queue_checkpoints.py. Four Python tests and three C++ suites pass. FEAT.838 supersedes the earlier combat hold for bounded instant reads. No extra markers.

## Independent review 2026-12-27 · 728370744c20 · high821

- reviewer: high821
- model: Codex high
- day: 2026-12-27
- sha: 728370744c20
- verdict: land
- check: test_queue_checkpoints.py, indemma-libs:TestCommandRunner
- source: storage/readings/indemma-info/high821.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

### Joint client verification, 27 December

Pushed fix/client-reads-joint-1227 with the reviewed files on release main da3e28cd31. Implementation 560ee1ff4a, ticket trailers only at 6a6e05e598. Diff of all 22 changed files against reviewed b79678f320 is empty. Requires indemma-libs feat/combat-reads @ ffb844cb82ce73e71324a413346bca436e14b894 for quiet version 3 and marker evidence, including e47d874. See storage/readings/indemma-info/ctest838.log (5/5), joint-560ee1ff4a.log (15/15 Godot and 22 Python), joint-python.log (45/45, union of available modules from prior gate and current landing list plus automatic gate contract). No live session. A one-shot XP or stat request refused in a race with input may wait until the next trigger. Command success cannot be inferred. No extra commands sent for checkpoints.
