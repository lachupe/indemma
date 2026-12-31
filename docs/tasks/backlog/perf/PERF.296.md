---
id: "PERF.296"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/performance-track.md"
fast_check: "wave5_ux_smoke, emote_picker_smoke and tell_echo_smoke"
deep_check: "Compare the same long lines and repeated message bursts with and without automatic links on the same client."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
verification: {"measurement": "Compare long plain and tagged transcript bursts before and after with identical link and echo output."}
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.296 — Avoid copying the remaining transcript at each character during link detection

## Goal and scope

The player asked on 28 December “What else can we safely optimize before tomorrow's alpha? Investigate in parallel, align with the bake and laptop performance sessions. Still no tests or bakes on arch.”

At f06e58b422 ConsolePanel.linkify_bbcode processes committed lines, log lines and viewed text. In _linkify_segment each ordinary character requests the entire remaining suffix three times, or four in board context. This creates quadratic work on long plain segments. No new runtime measurement. The laptop message latency numbers predate other session fixes and cannot be attributed to this path.

ConsoleLines owns console.line. Keep the change local to ConsolePanel formatting. Bypass link parsing when none of the five exact starters occurs anywhere in the input. Check only a bounded prefix at candidate offsets. Preserve URL state, whole-word boundaries, board context, Unicode, emotes, speaker links, malformed tags and the separate hint and echo paths. Do not change transcript storage or selection.

## Acceptance and validation

- All plain and tagged text without a link starter returns unchanged. Compare mixed paragraphs with existing links, Justice both in and outside board context, FAQ, news, viewed text, speaker names and emotes. Confirm echoes remain intact.
- Exercise wave5_ux_smoke, emote_picker_smoke and tell_echo_smoke. Time long unlinked lines and bursts separately from paint and network delivery.
- Keep this independent of the reviewed resource preload branch. Findings at storage/topics/crowd-native-1227/prod/alpha-hud.md.

## Validation

Run tests/wave5_ux_smoke.gd, tests/emote_picker_smoke.gd and tests/tell_echo_smoke.gd for identical tagged and untagged output. User approved implementation on 28 December. Measure long lines separately. No tests or bakes on Arch.

## Acceptance

- Preserve all existing markup and link behaviour, including Unicode, echo and emote paths. - Avoid scanning every suffix of a plain line and bound comparisons where links are possible.

## Alpha handoff, 28 December

Sent perf/alpha-post-nb4-1228 @ d28f36fa37 for landing after nb4, board 889a625c45df. Independent static review LAND. Rented 12 Python modules passed, 15/18 Godot passed including props_smoke (70506), startup_monitor_smoke (2800) and wave5_ux_smoke (60). Three extra failures in hut_frontage, murals and feature_dressing have byte-identical diagnostics on unmodified 4f55149a15. See storage/topics/crowd-native-1227/prod/alpha-runtime-1228.md. Timings remain open.

## Closing reason 2026-12-31

In the game since 8a94353854: link detection no longer copies the transcript. No timing after the change was recorded.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
