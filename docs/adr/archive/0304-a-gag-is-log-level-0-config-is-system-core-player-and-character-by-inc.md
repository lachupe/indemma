# 0304 — A gag is Log level 0; config is system, core, player and character by includes; shipped templates are copied and become the player's
Status: superseded by 0480
Date: 2026-12-09   Decided by: the user (items 1-5); Fable, on the user's questions (items 6-7)
Tags: input, ui, log, client   Tickets: FEAT.456, FEAT.547, FEAT.575, FEAT.576, FEAT.577, FEAT.579   Amends: ADR 0302 (items 6, 7, 9)

## The user's words
2026-12-09, on ADR 0302's design:
> gag at least shall become part of log level, right? It's just literally log level 0, and the config and tooling of gag
> should work on log level.
> We probably need to allow the users to assign the log levels themself in general. (and possibly collect this data and
> weight in, but thats for the future)

> i think template (the char or class specifics) should come after character.
> system, core, player, character.

> template consists of two - core and player templates provided by me and once they are take over by the player - they
> become player templates.
> They should still be there, but then it's players decision. He most likely should bring his config, run AI on it and
> generate his own core and player files, which we then have to import and make default.

> All files are included.
> We log in profile Woland:
> profile woland
> indirectly imports system (i guess default, always there)
> directly imports core
> directly imports player

> Setup UI shall somehow explain and allow to settle down on the setting. Probably my defaults explained once and with
> offer to use prompt with documentation.

> The actual bindins, aliases slots, highlightys, actions etc editors.
> They currently edit single lines.
> How do we save this, given our complex structure? We show where the line comes from?
> We add tabs?
> It should be very clean what you are editing.
> It should be easy to have a whole and / or sorted list in front of you.

> My template should have simple, clear sections explaining what is for what, and how it works.
> BTW, when I say MY. I mean exactly my configs, not "dukes"

The user named their powwow folder on the test machine and its `pow` subfolder: "This is already kind of structured into
core, main config and character subconfig."

## Context
ADR 0302 put a shipped template as a layer under the player's core, layered and never copied, and kept `#gag` as a kind
of rule beside the Log's levels.

## Decision
1. **A gag is Log level 0.** No gag flag and no gag store: `#gag PATTERN` writes `#level PATTERN=0`; the Gags editor is
   the Log levels editor.
2. **The player assigns Log levels**, to a line's text or a message's kind id (`#level`), from the editor and from a
   Log line itself. Collecting players' levels to weigh the shipped ones is for later.
3. **Four levels, later wins: system < core < player < character.** System is always read, named by no line. A
   character's file is the root and includes its core and its player file; an included file is laid where its
   `#include` stands. Reading by Fable, to be confirmed: "player" is a way of playing (a warrior's keys, a caster's)
   shared by the characters that play that way; core is what all of one person's characters share.
4. **A template is copied and then the player's.** The shipped core and player templates are copied at setup and are
   the player's files from then on; the originals stay beside them to read, compare and copy again. An update to a
   template does not reach a copy. A player who brings their own config makes core and player files with the
   conversion prompt, and the client imports them as theirs.
5. **The templates are the user's own powwow setup, exactly**, converted; each file in short sections opened by a
   comment saying what the section is for and how it works.
6. **First setup** explains the proposed setup once, by the template's own sections, and offers: use it, bring my own
   (the prompt and the manual, then Import), or start empty.
7. **The editors** show, a tab a kind, the whole effective list of the character, sortable, with the file each line
   comes from and a file filter; a line of the player's is edited in place in its file; a system line is overridden
   in the file chosen in "Save to", never edited; comments and order of a file are kept.

## Why
The user's words above.

## Consequences
- ADR 0302 item 7's layer order and "layered, not copied", and item 9's template list, are replaced by items 3-5 here;
  its item 6 gains item 1. The rest of 0302 stands.
- docs/tasks/client-language/design-1209.md sections 3 to 6 are rewritten to this record.

## Sources
docs/tasks/client-language/design-1209.md; ADR 0302, 0159, 0277.
