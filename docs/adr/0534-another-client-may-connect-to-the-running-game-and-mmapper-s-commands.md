# 0534 — Another client may connect to the running game, and MMapper's commands come back as a layer
Status: accepted
Date: 2026-12-23   Decided by: the user
Tags: client, input, protocol, testing   Tickets: FEAT.737, FEAT.738, FEAT.720, FEAT.744, FEAT.747
Changes: 0470 items 4 and 14

## Evidence
- 2026-12-23: "normal connection for normal client, which you can also use for deep debugging though the normal tools we offer."
- 2026-12-23: "a sort of compatibility mode with some mmapper commands ... a layer they enable / disable in settings."
- 2026-12-23: "you need some access to the direct mume link data, as it comes and without client interference."; on the plan of `Indemma.Wire`: "Build it"
- 2026-12-23: "i want you to be able to tell, that this was 2 packets, joined, as this original text, with this line endings, got processed by this and that actions"; "check if the tcp part is possible without much fuss"

## Context
FEAT.720 gave an agent a way into the running game of its own: a call file, tokens, a protocol, bound to the developer options.
It carries the same text and the same typed lines a MUD client's connection carries.

## Decision
1. The game itself listens for a text client: one at a time, on this computer alone, behind an ordinary setting that is off as
   shipped. It is no developer option. The standalone core program stays for players who do not run the game (0470 item 14).
2. A connected client reads what the terminal shows and types as the player does. What an agent needs beyond text is a client
   command anyone may use, not a second protocol. The attached session goes once the commands cover it.
3. Two bounds hold. A line MUME hides is hidden from the client's screen and from every record. A connected client cannot
   switch Player scripts on, for a web page or another user of the computer can reach a local port; HTTP is closed unread. The
   commands that change the running client (`#drive set`, `#drive call`) need Player scripts on, and those that work it as hands do are
   taken from a line typed by hand or from the connected client, never from a key, alias, action or timer while scripts are off.
4. MMapper's `_` commands are a layer of the client, off as shipped: a line is turned into the client's own command before it
   runs. The core still knows none (0470 item 4). Door lines follow 0481 items 8 and 9. Commands that edit MMapper's map are not carried.

5. A connected client may also ask for MUME's bytes, both ways, as they pass and before the client reads them (GMCP `Indemma.Wire`, base64). They are
   taken where MMapper's core has undone MUME's compression, for a listener that comes later could not. They are exact, but a piece that holds the pass
   phrase or the account's name is masked, marked and keeps its place and size. It only listens. Test sessions keep the same form.
6. While the bytes are recorded the core says with each package what it was made from: a line or telnet message of MUME's with its places in the
   bytes, a timer, the client, the connection. It is stamped where the core handles the line and travels with a line that is held back; it is never
   guessed from content or time. The client adds each read of the socket, what the rules and actions did, and the places on the screen, and
   `trace` tells them together. A read stands for the network packet: packets that came within the same millisecond are one read, and TLS hides them.

## Why
One way in, the way every MUD client knows, in place of two; and players who come from MMapper keep the lines on their keys.

## Consequences
- Any program of this computer can play the character while the setting is on, as with MMapper.
- A tool asks beside the text, as GMCP `Indemma.Do`, for while MUME hides what is typed every typed line is the pass phrase. It names the
  same commands anyone types (`#inspect`, `#drive`); the call file, its tokens and `InspectorAttach` are deleted.
- The off-as-shipped default of both settings is the implementer's choice; the user may overturn it.

## Sources
FEAT.720, FEAT.737, FEAT.738, FEAT.744; MMapper `src/parser/AbstractParser-Commands.cpp`, `src/proxy/connectionlistener.cpp`.
