# Indemma — glossary

Terms for playing MUME through the client: the text streams, the rules that shape them, and
input. Geometry and map terms live in the geometry docs.

## Text streams

**Transcript**:
MUME's text and the player's commands as they came, in order, with no Gags or other client rules.
Only the room-description switch can hide lines from view; nothing is ever removed.
_Avoid_: main tab, raw log, unfiltered (as a name)

**Log**:
The compact text view the player reads while playing: the Transcript with Gags applied.
_Avoid_: important log, filtered log

**Line rule**:
A user-defined pattern matched against each incoming line, together with what to do with a
matching line: an Action, a Gag (an Action of its own), a Highlight.
_Avoid_: filter

**Action**:
A Line rule in powwow's syntax (`#action [>label] PATTERN={COMMANDS}`) whose commands run when a line
of MUME's matches; it may send to MUME (ADR 0156). Kept in the Core's or a character's config file,
switched on and off by its label.
_Avoid_: trigger

**Gag**:
An Action (`#gag PATTERN`) that keeps matching lines out of the Log. The Transcript still has them.
Saving a Gag does not reprocess lines already shown. The Gag list of before (`gags.txt`) is gone:
`#gag` lists the Gags.
_Avoid_: stub, stubbing, ignore, ignore list, filter, Gag list

**Highlight**:
A Line rule that draws a matching line, or a part of it, louder in the Log: a colour and bold,
and for the lines not to be missed a short glow (pulse) or also a brief notice beside the
player's frame (notice). One client-wide Highlight list, `highlights.txt`.
_Avoid_: mark (Powwow's word), trigger, alert

**Stub**:
A labelled MMapper package or client handler whose real sender or UI comes later.
_Avoid_: using it for Gags

**Info sheet**:
MUME's multi-line reply to `info`: who the character is, abilities, bonuses, pools, experience,
coins and effects. A sentence MUME wraps over two lines is still one line of the Info sheet.
_Avoid_: info command (the command, not its reply), score sheet

**Log & Transcript settings**:
The one dialog for every setting of the Log and the Transcript, opened by the gear on the prompt line;
the menus' switches for them are shortcuts to the same values.
_Avoid_: log options, console settings

**Split scrollback**:
Scrolling back splits the view: the upper part shows the history being read, the lower part stays
live with the new lines. Reaching the end, or Escape, joins them again.
_Avoid_: pause, scroll lock

## Input

**Command**:
Anything a player action can run: a client built-in (close a dialog, open the map) or text sent
to MUME after Alias expansion.

**Alias**:
A client-side name that expands into one or more Commands, with `$0` for its whole argument and
`$1`, `$2`… for single words. Lives in Indemma. MUME's own server-side aliases are separate and
know nothing of the client.

**Binding**:
A pairing of an input (key, key chord, mouse button, wheel, click) with a Command,
inside one Input context.

**Input context**:
Where a Binding applies: a dialog, text entry, play, global. Contexts stack; the top-most one
holding a Binding for the input wins. Escape is a different Command in different contexts.

**Prompted binding**:
A Binding marked as needing input: it opens one small field, always at the same spot, labelled
with the binding's own label (`target:`, `door:`, `tell:`). Enter runs the Command with the
typed text as its argument (`$0`, `$1`…); Escape cancels.

**Client command**:
A Command typed with a `#` prefix (`#action`, `#gag`, `#alias`, `#bind`, `#var`, `#reload`, `#import`, `#print`, `#show`); never
sent to MUME. Every rule kind can be managed by Client commands as well as in the UI and files.

**Core profile**:
The aliases, bindings and starting variable values shared by every character, in the player's rules folder (with the
include files it names, such as `aza`).

**Character profile**:
A layer over the Core profile for one MUME character; its entries win (its Actions and Gags too).

**Shipped core**:
The system level: the rules every player has, always read under their own: the shipped keys and a few aliases
(`data/config/system/`, origin `system`; ADR 0305). Not the Core profile, which is the player's `config/core.txt`.

**Include file**:
A config file another one takes in with `#include NAME`, laid where the line stands so the lines after it win: `core`
(the player's `config/core.txt`), the player's own `config/include/NAME.txt`, or a shipped one such as `keys-classic`
(ADR 0304, 0305). Read only, but for core.
_Avoid_: import (that is `#import`, which copies a file's lines into a profile once).

**Close dialog**:
The one Command that closes the top-most open dialog, whichever it is. There is no per-dialog
close Command. Top-most is the one opened (or shown again) last: each Escape closes one, newest
first, and the one below is then the top (FIX.233). Every window and card that can stand open
together joins it: the thing card, the examine card, the character sheet, the trade windows.

**Locked fallback**:
The menu button and Ctrl+Shift+Esc, which always open the keys and aliases settings and cannot be
rebound.

## Equipment

**Equipment doll**:
The view of one character's equipment: their figure, slightly turned, with each worn item in a
large slot at its place on the body. The same doll shows the player's own equipment and what an
examined player or mob is using; only the player's own takes drags and actions.
_Avoid_: paperdoll, silhouette (the old flat figure), inventory (the carried items beside it)

**Hand**:
One of the character's two hands, right and left (the character's, not the screen's). A
wielded weapon, a held item and a light each take a Hand; there are no extra "held" or "light"
hands. A shield takes the left Hand; a buckler is worn as a shield but takes no Hand.
_Avoid_: weapon slot, held slot, light slot

**Two-handed wield**:
A weapon wielded with both Hands, shown by MUME as `<wielded two-handed>`. A plain `wield`
wields one-handed where the weapon allows it; `wield <item> 2` wields it two-handed, and `wield 2` /
`wield 1` change the grip of the weapon already wielded (MUME's help, wield.txt). The mode is
chosen at each wield, not fixed per item, and its stats differ.
_Avoid_: two-hander (for the mode; fine for a weapon that only allows it)

**Refusal**:
MUME's answer that an equipment or item command did not happen, as MMapper reads it. The client
sends what the player asks and shows the Refusal; it does not forbid moves in advance.
_Avoid_: error, validation

## Map

**Zone**:
A named region of the MUME map, as MMapper's map names it for each room (43 today: the Shire,
the Lhun Valley, Angmar ...). Every room is in one Zone; the land round the rooms belongs to the
Zone of its nearest room. Each Zone has a painting (Freyja's, or one made later) and a description.
_Also_: area (MMapper's and MUME's own word; the same thing)
_Avoid_: region (the overlays' word for a look shared by several Zones), territory

**Zone card**:
The card that shows one Zone: its painting and its description, opened by a click on the Zone
on the zoomed-out map or on its Zone found notice.

**Zone found notice**:
The quiet notice that the player entered a Zone for the first time, in Discovery mode only.

## Map editing

**Map-edit session**:
One announced sitting where the player walks a part of the map and files map-edit requests, run by a
dedicated map-edit coordinator with a few workers. It ends when the player says the Edit pack is done.
_Avoid_: session alone (the code's session is the link to MUME)

**Edit pack**:
The map-edit requests of one Map-edit session, checked, baked and landed together when the player says
the pack is done; nothing is baked or landed before that.
_Avoid_: pack alone (the store's packs are data folders)

**Batch**:
The requests one worker takes on in one go, before it hands off to a fresh worker.

**Clash**:
Two rooms the player's rough move left standing in the same place. Allowed while an Edit pack is open, shown,
and resolved before the pack is done; automatic layout never makes one.
_Avoid_: overlap (rooms over and under one another, or a miniature inside its anchor room, overlap by design)

**Space**:
A local coordinate system holding member rooms, laid out in its own coordinates while they belong to it; their
world place is unused meanwhile and comes back when they leave. Membership is all a room's joining or leaving
changes. A space has a stable id and a name, which may be a made-up one ("a village in Dunland #32"), and may hold
spaces of its own (Moria and its halls).
_Avoid_: anchor (a space is not pinned to a room)

**Portal**:
Where a Space is entered from the frame round it, one for each way in: its own position, size and look, placed
automatically and movable and stretchable by hand. One-way ways out need none.
_Avoid_: entrance room, door (a door is a room's side)

**Instance**:
A Space drawn as a place of its own, entered through its Portals.

**Miniature**:
A Space whose Portal shows a window into it, drawn small where it stands; for two or three rooms that must fit
into one.
