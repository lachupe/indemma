# Play readiness: Log Gags and the input layer (the user's design, 2026-10-15)

Agreed in a grilling session with the user. Terms are in [CONTEXT.md](../../../CONTEXT.md); the
engine decision is [historical ADR 0001](../../adr/archive/0001-gags-in-a-client-engine.md). Order of work: room info
and stats (landed: FIX.214, FEAT.27), then lines and Gags, then input.

| Record | Piece |
|---|---|
| [FIX.215](../backlog/fixes/FIX.215.md) | Every line starts clean (GA, glued prompts), tests on both sides |
| [FEAT.34](../backlog/features/FEAT.34.md) | Gag engine, `gags.txt`, groups, hit counts, reload, `#gag` |
| [FEAT.35](../backlog/features/FEAT.35.md) | Gag editor: click a Log line |
| [FEAT.43](../backlog/features/FEAT.43.md) | Highlights: a Line rule that draws focus, `highlights.txt` |
| [9.7](../archive/imports-before-1012/features/9.7.md) | Commands, aliases, variables, bindings, Input contexts, profiles |

## Lines (FIX.215)

- The client's line assembler ends a line at every go-ahead (GA/EOR), whether or not MMapper's
  inserted `"\n"` chunk arrives (MMapper: `src/proxy/proxy.cpp:659-669`).
- A prompt glued to the front of a line (no GA came) is stripped before Line rules see the line;
  captured examples in `docs/combat-messages.md:82`, `:403`.
- Tests: an MMapper unit test for the inserted newline (`isMissingNewline`); a client test feeding
  prompt + GA + text, and the glued no-GA form. Why MUME sometimes sends no GA: a live-check note,
  not a guess.

## Gags (FEAT.34, FEAT.35)

- Client-side C++ engine (ADR 0001); narrow surface: add rule, remove rule, match line -> rule id.
  GDScript twin as the reference for tests. Every rule compiles to one regex string.
- Matched from line start against the plain text (ANSI stripped), to line end unless the rule ends
  in `*`.
- Syntax: `*` any text, also across words and inside a word; `%w` exactly one word; `%d` a number;
  `{a|b|c}` one of these; `re:` prefix for a raw regex. Exact lines go in a hash set.
- Colour condition, optional, per part of the line: a placeholder or word must be shown in a named
  attribute (bold, red, green ...), never raw codes (the user's Powwow config matched `1m$1 tells
  you`).
- One client-wide `gags.txt` (no per-character Gags): one rule per line, `# comments`,
  `[group]` headers, an optional trailing colour condition. Groups can be switched on/off from the
  Log's menu; each rule keeps a hit count, shown in the rule list.
- Reload: automatically when the file changes on disk, and a menu item. Lines already in the Log are
  not reprocessed. The Transcript always keeps every line.
- MMapper's own ranking stays; Gags apply on top of the Log it sends.
- Editor (FEAT.35): click a Log line; drag over any span (words or part of a word) to make it `*`;
  click a word to cycle literal -> `%w` -> `%d` (numbers) -> `*`; Alt-click to make it a choice
  `{...}` and type the alternatives; a coloured word offers its colour as a condition; default
  action ignore. Extends or replaces today's `src/runtime/hud/log_rule_editor.gd` for Gags.
- Client commands: `#gag`, `#ungag`, `#reload`.

## Highlights (FEAT.43)

Decided 2026-10-15: the coordinator's recommendation, to which the user said "continue". From the
user's Powwow review: highlights matter less than Gags but must draw focus ("more effects, more
colours, make sure we don't miss them").

- A Highlight is a Line rule action beside the Gag, in the same client engine and syntax
  (`src/session/gags/`: HighlightList is a GagList with its own file, engine instance and state).
- `highlights.txt` beside `gags.txt`, not a marker in it: a Gag drops a line and a Highlight shows
  it louder, their groups are switched apart, and `gags.txt` keeps the plain syntax `#gag` and the
  Gag editor write. A new file is the starter list (HighlightStarter), from the user's Powwow
  `#mark` lines and `#print` substitutions.
- Line syntax: `RULE [@ CONDITION] => [PART:] COLOUR [bold] [pulse|notice]`; PART is `$N`, a word of
  the rule or a `re:` named group, none for the whole line. Colours: MUME's names in a muted palette
  (HighlightRule.PALETTE). The first rule matching wins; a gagged line is not highlighted.
- Levels: 1 colour and bold in the Log (the part or the whole line, MUME's colours kept outside the
  part); 2 also a short glow of the line (`hlpulse`, timed by the clock) on a faint lasting ground;
  3 also a notice of a few seconds right of the player's frame (HighlightNotice). Level 3 in the
  starter only for tells, PANIC, being bashed and poison. No sound for now.
- The Log only (the Transcript is untouched). The Log's menu: "Highlight this line…" opens the Gag
  editor in highlight mode (part, colour, bold, attention), the Highlight groups as checks, Reload
  reads both files. No play tooltips.

## Input (9.7)

- Every key, chord, mouse button (left, right, middle, wheel up/down/left/right, buttons 4/5, each
  with Shift/Ctrl/Alt/Meta, double click) leads to a Command: a client built-in or text sent to MUME
  after Alias expansion.
- Bindings live in stacked Input contexts: the top-most dialog, text entry, play (3D view, unit
  frames, Log, minimap), global. The top-most context binding the input wins.
- Mouse clicks on things are Bindings with the thing as a variable: `$mob`, `$player`, `$item`,
  `$door`, `$room`. Defaults: left click on a mob/player `#var target=$mob`; right click the context
  menu; left click on ground walk; double click and buttons 4/5 unbound. Selecting and focusing
  windows stays plain UI, not rebindable.
- Escape is three Commands, not twelve handlers: Close dialog (the top-most open dialog), Leave
  field (keeps the typed text), Play escape (large map, then first-person look, then camera reset).
- Prompted bindings: a binding marked "needs input" opens one small field, always at the same spot,
  labelled with its label (`target:`, `door:`, `wimpy:`, `tell:`, `narrate:`); Enter runs its
  Command with `$0` (all) and `$1`, `$2` ... (words); Escape cancels. No double taps in the MVP.
  Ctrl+T is taken (transcript); pick another default for tell.
- Aliases: `#alias tt=tell $target $0`, `;` separates commands, `$name` client variables
  (`#var target=$0`).
- Client commands with `#`, for everything: `#alias #unalias #bind #unbind #var #gag #ungag
  #reload #import #export`. The existing bare-word client commands (`mgoto`, `socials`, geometry
  commands) keep working.
- Profiles: a Core profile and a Character profile (entries win) for aliases, bindings and starting
  variable values; Gags are client-wide. Plain text files in Godot's user folder (`aliases.txt`,
  `bindings.txt`, `vars.txt`, `gags.txt`, per-character files beside them), with menu items Open
  rules folder, Import, Export, Reload.
- Defaults reproduce today's keys (KeyMap, fight keys, slots ...) except that Escape is unified as
  above. Locked fallback: the menu button and Ctrl+Shift+Esc always open the keys and aliases
  settings, which can reset to defaults.
- Not now: importing the user's Powwow setup (later, by the user), triggers, double taps, the web
  export.
