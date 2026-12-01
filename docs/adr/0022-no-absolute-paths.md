# 0022 — No absolute paths in committed files; machine facts live in machine.conf
Status: accepted
Date: 2026-10-21   Decided by: the user
Tags: tooling, process

## The user's words
> make this a machine-dependent setting, this is the Xth time we fuck this up

## Context
The repo runs on two machines with different home directories; tools hard-coding one machine's paths broke on the other.
Gates ran `--jobs=1` at nice 19 on an idle 12-core machine, and logs vanished when a RAM `/tmp` filled.

## Decision
No absolute home paths in tools, src, tests, data, scripts or docs; locations come from map.conf, `tools/store_paths.py`,
`res://` or the git common dir. Anything that differs per machine or role (niceness, Godot slots, gate jobs, stagger,
scratch, SCREEN, CAPTURES, ROLE, TEST_HOST) is a `machine.conf` key read by `tools/machine.sh`.

## Why
Hard-coded paths and per-script guesses broke runs on the other machine, again and again.

## Consequences
AGENTS.md principle 7; the docs audit counts home paths as a ratchet.

## Sources
The coordinator's notes, 2026-10-21.
