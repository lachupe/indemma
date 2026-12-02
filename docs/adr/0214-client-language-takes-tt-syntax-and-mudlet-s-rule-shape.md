# 0214 — Client language takes tt++ syntax and Mudlet's rule shape
Status: accepted (the direction); the details proposed by the Release build session
Date: 2026-12-02   Decided by: the user (2026-12-02)
Tags: input, ui, log   Tickets: FEAT.457, FEAT.456

## The user's words
> There is no need to repeat powwow patterns, take a look at mumecockpit or mudlet too. This were two modern and popular
> solutuons

> Shall we move to more mudlet and cockpit alike style in general then?
> Aliases, hotkeys?
> For me its ok, anyways i will convert with your help

## Context
The client language (ADR 0148, 0156, 0159) took powwow's syntax: `#bind KEY=CMD`, `#alias NAME=CMD`, `#action PATTERN=
{CMD}` with `$1`/`&1`, `>label` groups. The two modern clients MUME players use are Mudlet (rules as records in a group
tree, edited in a UI) and MUME Cockpit with its browser sibling webcockpit (TinTin++ syntax; webcockpit fans actions
out and keeps system and user rules apart). Read from source: <storage>/line-engine-1202/modern-clients.md.

## Decision
1. **Text form is tt++'s**, as MUME Cockpit and webcockpit write it: brace arguments, `%1`-`%99` and tt++ wildcards,
   `$var`, `;` between commands. `#alias {NAME} {COMMANDS}`, `#action {PATTERN} {COMMANDS} {PRIORITY}`, `#gag`,
   `#highlight`, `#substitute`, `#variable`, `#macro {KEY} {COMMANDS}` for keys and clicks (tt++'s word; `#bind` goes),
   `#class {NAME} {open|close|kill}` for groups (replacing `>label`), each with its `#un...` form; Indemma's own verbs
   (`#route`, `#sound`, `#window`, `#target`, ...) keep their meaning and take the same brace form.
2. **Rules are records, Mudlet's shape**: name, group (a `#class`), enabled, order, kind-tagged patterns, fields. The
   UI (keys window, rules editor) edits the record as a group tree; the console and a text editor write the tt++ line;
   both are one store, the layer files of ADR 0159.
3. **One conversion, no second parser**: the shipped files, the presets and every player's files convert once, with a
   `.bak` (as ADR 0148 did); the powwow parser is deleted with it (AGENTS.md principle 1). The user's own powwow habits
   (include `aza`) convert with the same tool.
4. Later, not the first step: importers for a tt++ profile (MUME Cockpit) and a Mudlet XML package.

## Why
The user's words: the modern clients MUME players know are the model, and the user converts their own files.

## Consequences
- Supersedes ADR 0148's file syntax (`#bind KEY=CMD`; its rule that every input runs a command stands), ADR 0156's
  powwow patterns and ADR 0213 item 2's console form (now this ADR's).
- Price: parser and conversion tool 1 session day; keys window, help pages and docs 0.5; about 1.5 days, one session, no
  worker. It lands before ADR 0213's step 3, so the engine parses one language once.

## Sources
<storage>/line-engine-1202/modern-clients.md; ADR 0148, 0156, 0159, 0213; docs/current/hud-and-input.md;
github.com/Khazdul/mumecockpit, github.com/Khazdul/webcockpit (spec.md §3), github.com/Mudlet/Mudlet (src/TTrigger.h).
