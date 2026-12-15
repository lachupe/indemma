# 0214 — Client language takes tt++ syntax and Mudlet's rule shape
Status: superseded by [0302](../0302-the-client-language-stays-powwow-form-one-line-engine-in-the-libraries.md)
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
3. **One conversion, no second parser, no converter kept**: there are no players' files yet, only the shipped files,
   the presets and the user's own; they are converted once in slice 3 by a throwaway script, checked by the new
   reader, and the script is not kept (the user, 2026-12-02, on a C++ converter: "What for?"). The powwow parser is
   deleted in the same landing (AGENTS.md principle 1).
4. Later, not the first step: importers for a tt++ profile (MUME Cockpit) and a Mudlet XML package.
5. **Key names are theirs, exactly** (the user, 2026-12-02: "We shall also use exactly the same keys names, at least the
   base"): webcockpit's, which are tt++ veterans' readable names and match Mudlet's: `F5`, `Numpad0`-`Numpad9`,
   `NumpadAdd`, `Ctrl+Shift+A`, `Alt+Left`; tt++'s escape forms (`\eOp`, `\e[15~`) are read and kept as written. Our
   `Keypad 8` becomes `Numpad8` in the one conversion. Mouse clicks keep our names (neither client has them).
6. **Our commands are careful and consistent** (the user: "We should be careful and consistent with our additions to the
   commands"). A verb tt++ has keeps tt++'s name, arguments and meaning; where Mudlet has the thing and tt++ not, its
   name follows Mudlet; an Indemma verb exists only where neither has one (`#route`, `#sound`, `#window`, `#target`,
   ...), takes the same brace form, and never reuses a tt++ name for another meaning. All verbs live in the one
   registry of ADR 0148 with their help page; a contract test lists the tt++ verbs we implement and refuses an Indemma
   verb named like a tt++ one.
7. **The handler is C++** (the user: "first create the language handler (all in C++?)"): the tt++ reader (braces, `;`,
   `%N`, `$var`, the rule lines and their records) is one C++ parser in indemma-libs, used by the line engine and, through
   the GDExtension, by the client. What a command does in the game (aliases' expansion into sends, `#window`, `#target`)
   stays in the client's command registry: it drives Godot's UI and MUME's sends, which the library does not see.

8. **Switched off** (the user, 2026-12-02, "agree"): a powwow label becomes a `#class`, and a closed class is a set
   switched off (tt++'s own way); a single rule switched off is written `#nop {off} #action {...}` (tt++ ignores the
   line, the file stays valid tt++; the rules editor flips it).
9. **Arrows** (the user, "agree"): written as webcockpit writes them, `Alt+ArrowLeft`; `Alt+Left` is read too.

## Why
The user's words: the modern clients MUME players know are the model, and the user converts their own files.

## Consequences
- Supersedes ADR 0148's file syntax (`#bind KEY=CMD`; its rule that every input runs a command stands), ADR 0156's
  powwow patterns and ADR 0213 item 2's console form (now this ADR's).
- Price: the C++ parser with its tests 1 day; the conversion tool and the GDExtension binding 0.5; keys window, help pages
  and docs 0.5; about 2 session days, one session, no worker. It is the first step of ADR 0213 (its item 9).

## Sources
<storage>/line-engine-1202/modern-clients.md; ADR 0148, 0156, 0159, 0213; docs/current/hud-and-input.md;
github.com/Khazdul/mumecockpit, github.com/Khazdul/webcockpit (its spec, section 3), github.com/Mudlet/Mudlet (src/TTrigger.h).
