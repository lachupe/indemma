---
name: indemma-gdscript
description: >-
  Write, change or review GDScript (.gd) in Indemma on Godot 4.7.2: read the style page, look engine names up instead of
  guessing, scan your own diff for the quiet Godot 3 and string-based idioms no check catches yet, and finish with the
  gate. Use before any .gd edit or review, on a typing or gdlint failure, or when unsure of an engine class, signal or
  method.
disable-model-invocation: true
---

# GDScript in Indemma

Runs in the assigned session. The rules live in one place, [the GDScript style page](../../../docs/current/gdscript-style.md)
(hard rules with what enforces each, where Indemma differs from the official guide, typed code in practice, nodes and
signals, hot paths). This skill is the procedure; it repeats none of the rules. Idioms first adapted from GodotPrompter
(jame581, MIT).

## Before writing

1. Read the page's "Hard rules" and the section for the job (typed data: "Typed code in practice"; nodes and signals;
   hot paths). Read the neighbouring script and the layer rules (docs/current/architecture.md#layers).
2. Look the fact up with `tools/facts.py who FILE|WORD` before deciding it in code (AGENTS.md principle 1).
3. Never write an engine class, signal, enum or signature from memory: from memory it is a Godot 3 or 4.0 name until
   proved. Read the [4.7 class reference](https://docs.godotengine.org/en/4.7/classes/index.html), or for a local
   grep-able copy of exactly this version run `godot --headless --doctool <storage>/godot-api` once per machine (scratch
   in `storage/`, never committed).

## Before hand-over: scan your own diff

Rules 1 and 5 of the page have no check yet, so you are the check. This must print nothing for lines you added:

```bash
git diff origin/main...HEAD -U0 -- '*.gd' | grep '^+' | grep -nE '\.connect\("|call_deferred\("|emit_signal\(|\.call\("|\byield\b|^\+\s*(onready|export) var|get_node\("|: (Array|Dictionary)\s*=|KinematicBody|rand_range|deg2rad|\.instance\(\)'
```

Each hit is a string-based or Godot 3 form, an unchecked node path, or a bare container on data you built in code (JSON
shapes may stay bare, page "Typed code in practice"). Rewrite it; a hit you keep needs a reason in the commit message.
Also confirm no comment lines were added.

## Review

Review a `.gd` diff against the same page and the same scan. A rule that is broken in review and has no check goes on
the ratchet list: report it in the hand-over so a ticket can turn it into a gate check (principle 1), never only into a
reminder.

## Finish

Run the gate for the touched folders (indemma-gate-and-hand-over). A new strict warning, `@warning_ignore` or gdlint
finding is fixed, not baselined; the page's rule 3 says when a ceiling may rise.
