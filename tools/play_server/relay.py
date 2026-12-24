from __future__ import annotations

import asyncio
import functools
import re
import socket
import ssl
import time

from tools.play_server import attendance, wire
from tools.play_server.exact import FROM_MUME, TO_MUME

HOST, PORT = "mume.org", 4242
LINES_PER_WINDOW, WINDOW_S = 20, 10.0
LEAVE_S = 600.0
ATTENDANCE_EVERY_S = 1.0
DEAD_LINK = ((socket.SO_KEEPALIVE, 1, socket.SOL_SOCKET), (socket.TCP_KEEPIDLE, 20, socket.IPPROTO_TCP), (socket.TCP_KEEPINTVL, 10, socket.IPPROTO_TCP),
             (socket.TCP_KEEPCNT, 3, socket.IPPROTO_TCP), (socket.TCP_USER_TIMEOUT, 40000, socket.IPPROTO_TCP))

LOOKING = {"look", "l", "examine", "exa", "inventory", "i", "inv", "equipment", "eq", "score", "sc", "stat", "info", "who", "where",
           "time", "weather", "exits", "ex", "help", "news", "date", "uptime", "practice", "prac", "affects", "aff"}
MOVING = {"north", "n", "east", "e", "south", "s", "west", "w", "up", "u", "down", "d", "sit", "rest", "sleep", "stand", "wake", "open",
          "close"}
HANDLING = {"get", "drop", "wear", "wield", "hold", "remove"}
LEAVING = {"rent", "quit", "yes", "no", "flee", "stand", "wake", "look", "l", "north", "n", "east", "e", "south", "s", "west", "w",
           "up", "u", "down", "d"}
ENDING = {"rent", "quit", "yes"}
BARE_ONLY = {"practice", "prac", "who"}
CLIENT_LINES = {"change viewer external"}
MENU_WORDS = {"list", "li", "menu", "quit"}
ACCOUNT, PASS_PHRASE = "<account>", "<pass phrase>"
ONE_LINE = re.compile(r"[\x00-\x1f\x7f-\x9f\u2028\u2029]")
OPEN_COLOUR = re.compile(rb"\x1b(?:\[[0-9;]{0,20})?\Z")
IN_THE_GAME = ("char.", "room.")
QUIET_PACKAGES = ("core.hello", "core.supports.", "core.keepalive", "core.ping", "mume.client.xml", "external.discord.")


class Guard:
    def __init__(self, attended=attendance.read, clock=time.monotonic):
        self.attended, self.clock = attended, clock
        self.phase, self.tail, self.lines, self.alone_since = "greeting", "", [], None
        self.until, self.left = None, False
        self.private = {}

    def heard(self, kind, value):
        if kind == "block" and value[0] == wire.GMCP:
            package = wire.package_of(value[1])[0].lower()
            if package == "char.name" or (self.phase == "menu" and package.startswith(IN_THE_GAME)):
                self.phase = "playing"
        if kind != "text":
            return
        self.tail = (self.tail + value.decode("utf-8", "replace"))[-400:]
        last = wire.plain(self.tail).rstrip().lower()
        if last.endswith("by what name do you wish to be known?") and self.phase != "playing":
            self.phase = "name"
        elif last.endswith(("password:", "pass phrase:")) and self.phase != "playing":
            self.phase = "password"
        elif last.endswith("account>") and (self.phase != "playing" or last.rpartition("\n")[2].strip() == "account>"):
            self.phase = "menu"

    def hidden(self):
        secrets = [(word, instead) for word, instead in self.private.items() if self.phase != "playing" or instead == PASS_PHRASE]
        return [(word.encode("utf-8"), instead.encode("utf-8")) for word, instead in sorted(secrets, key=lambda one: -len(one[0]))]

    def recorded(self, shown):
        if "text" in shown:
            shown["text"] = self.recorded_bytes(shown["text"].encode("utf-8")).decode("utf-8")
        return shown

    def recorded_bytes(self, data):
        for word, instead in self.hidden():
            data = re.sub(rb"(?i)(?:(?<!\w)|(?P<colour>\x1b\[[0-9;]*m))%s(?!\w)" % re.escape(word),
                          functools.partial(self.replaced, instead), data)
        return data

    @staticmethod
    def replaced(instead, found):
        return (found["colour"] or b"") + instead

    def begun(self, data):
        ends, words = data.lower(), [word.lower() for word, _ in self.hidden()]
        colour = OPEN_COLOUR.search(data)
        start = min([colour.start() if colour else len(data)]
                    + [len(data) - size for word in words for size in range(1, len(word)) if ends.endswith(word[:size])])
        while start < len(data):
            across = [at for word in words if 0 <= (at := ends.find(word, max(0, start - len(word) + 1))) < start]
            if not across:
                break
            start = min(across)
        return len(data) - start

    def sent(self, line):
        if self.shown(line) != line and line.strip():
            self.private[line.strip()] = self.shown(line)
        after = {"name": "checking", "password": "checking"}.get(self.phase)
        if self.phase == "menu" and line.strip().lower().startswith("play "):
            after = "playing"
        if after:
            self.phase, self.tail = after, ""

    def shown(self, line):
        return {"greeting": ACCOUNT, "name": ACCOUNT, "password": PASS_PHRASE, "checking": PASS_PHRASE}.get(self.phase, line)

    def look(self):
        present = self.attended()
        if present is not None:
            self.until, self.alone_since, self.left = present.get("until"), None, False
        elif self.alone_since is None:
            over = max(0.0, time.time() - self.until) if self.until is not None else LEAVE_S
            self.alone_since, self.left = self.clock() - over, True
        return present

    def just_left(self):
        self.look()
        left, self.left = self.left, False
        return left and self.phase == "playing"

    def refusal(self, line):
        return self.why_not(line) or self.pace()

    def why_not(self, line):
        present = self.look()
        words = line.strip().lower().split()
        if ONE_LINE.search(line):
            return "a line holds a control character: one command goes in one line of plain text"
        if ";" in line and self.phase not in ("name", "password"):
            return "a line holds `;`: one command at a time"
        if present is None:
            if self.phase == "playing" and words and words[0] in self.leaving():
                return ""
            return "nobody attends: MUME forbids a character that acts without its player, so nothing is typed to mume.org"
        if self.phase in ("name", "password"):
            return ""
        if self.phase in ("greeting", "checking"):
            return "MUME has not asked for anything yet: one answer to each prompt"
        if self.phase == "menu":
            if not words or words[0] in MENU_WORDS:
                return ""
            if words == ["play", present["character"].lower()]:
                return ""
            return "at the account menu only list, menu, quit and play %s pass" % present["character"]
        if " ".join(words) in CLIENT_LINES:
            return ""
        if words and words[0] not in LOOKING | MOVING | HANDLING | LEAVING | set(present.get("allow", [])):
            return "'%s' is not on the live list; the player allows it with attend --allow=%s" % (words[0], words[0])
        if len(words) > 1 and words[0] in BARE_ONLY:
            return "'%s' passes only without a word after it" % words[0]
        if len(words) > 1 and words[0] == "drop" and "all" in words[1]:
            return "dropping everything does not pass"
        return ""

    def leaving(self):
        return LEAVING if self.clock() - self.alone_since < LEAVE_S else ENDING

    def package_refusal(self, name):
        if name.lower().startswith(QUIET_PACKAGES) or name.lower() == "core.supports":
            return ""
        if self.attended() is None:
            return "nobody attends: %s is not sent to mume.org" % name
        return "%s is not sent to mume.org by a test" % name

    def pace(self):
        now = self.clock()
        self.lines = [t for t in self.lines if now - t < WINDOW_S]
        if len(self.lines) >= LINES_PER_WINDOW:
            return "over %d lines in %d s: a test does not flood MUME" % (LINES_PER_WINDOW, WINDOW_S)
        self.lines.append(now)
        return ""


class Relay:
    name = "mume"

    def __init__(self, host=HOST, port=PORT, tls=True, guard=None, session=attendance.SESSION):
        self.host, self.port, self.tls = host, port, tls
        self.guard = guard or Guard(attended=functools.partial(attendance.read, session))
        self.upstream, self.record, self.client, self.refused = None, None, None, 0
        self.partial, self.heard_at, self.opening = b"", 0.0, False

    async def serve(self, reader, writer, record):
        if self.upstream is not None or self.opening:
            record.add("guard", {"refused": "a client", "why": "the last connection to mume.org is still open"})
            writer.close()
            return
        self.record, self.client, self.partial = record, writer, b""
        self.guard.phase, self.guard.tail = "greeting", ""
        context = ssl.create_default_context() if self.tls else None
        self.opening = True
        try:
            mume, self.upstream = await asyncio.wait_for(
                asyncio.open_connection(self.host, self.port, ssl=context, server_hostname=self.host if self.tls else None), 15)
        finally:
            self.opening = False
        for option, value, level in DEAD_LINK:
            self.upstream.get_extra_info("socket").setsockopt(level, option, value)
        self.record.connected()
        self.heard_at = time.monotonic()
        listening = asyncio.create_task(self.hear(mume))
        watching = asyncio.create_task(self.watch_attendance())
        try:
            inbound = wire.Splitter()
            while self.upstream is not None:
                data = await reader.read(65536)
                if not data:
                    break
                for kind, value in inbound.feed(data):
                    self.from_client(kind, value)
        except ConnectionError:
            pass
        finally:
            self.client = None
            if self.guard.phase == "playing" and self.upstream is not None:
                record.add("guard", {"held": "the client is gone and the character is still in the game: rent or quit with `line`"})
                await listening
            else:
                await self.close()
                listening.cancel()
                await asyncio.gather(listening, return_exceptions=True)
            watching.cancel()

    async def watch_attendance(self):
        while self.upstream is not None:
            if self.guard.just_left():
                self.record.add("guard", {"attendance": "over", "why": "the character is still in the game: for ten minutes only the way out passes, then rent and quit"})
            await asyncio.sleep(ATTENDANCE_EVERY_S)

    async def hear(self, mume):
        inbound, held = wire.Splitter(), b""
        try:
            while True:
                data = await mume.read(65536)
                if not data:
                    break
                self.heard_at = time.monotonic()
                held = self.keep_bytes(held + data)
                for kind, value in inbound.feed(data):
                    self.record.add("mume", self.guard.recorded(wire.describe(kind, value)))
                    self.guard.heard(kind, value)
                    if kind == "option" and value == (wire.WILL, wire.MCCP2):
                        self.give(wire.option(wire.DONT, wire.MCCP2))
                        continue
                    if self.client is not None and not self.client.is_closing():
                        self.client.write(wire.encode(kind, value))
        except (OSError, ssl.SSLError) as error:
            self.record.add("guard", {"closed": str(error)})
        finally:
            self.record.passed(FROM_MUME, held, self.guard.recorded_bytes(held))
            self.record.add("guard", {"closed": "mume.org closed the connection"})
            self.upstream = None
            self.guard.phase = "closed"
            if self.client is not None:
                self.client.close()

    def keep_bytes(self, data):
        whole = len(data) - self.guard.begun(data)
        self.record.passed(FROM_MUME, data[:whole], self.guard.recorded_bytes(data[:whole]))
        return data[whole:]

    def from_client(self, kind, value):
        if kind == "text":
            self.partial += value
            while b"\n" in self.partial:
                line, self.partial = self.partial.split(b"\n", 1)
                self.line(line.decode("utf-8", "replace").strip("\r"), "client")
            return
        if kind == "block" and value[0] == wire.IAC:
            self.refuse("telnet", "no telnet option is numbered 255", "client")
            return
        if kind == "block" and value[0] == wire.GMCP:
            name = wire.package_of(value[1])[0]
            why = self.guard.package_refusal(name)
            if why:
                self.refuse(name, why, "client")
                return
        self.record.add("client", wire.describe(kind, value))
        if self.upstream is not None:
            self.give(wire.encode(kind, value))

    def give(self, data, shown=None):
        self.record.passed(TO_MUME, data, shown)
        self.upstream.write(data)

    def refuse(self, shown, why, who):
        self.refused += 1
        self.record.add("guard", {"refused": shown, "by": who, "why": why})
        if self.client is not None and not self.client.is_closing():
            self.client.write(wire.text("[play server] not sent: %s\r\n" % why))

    def line(self, words, who="server"):
        if self.upstream is None:
            return "not connected to mume.org"
        shown = self.guard.shown(words)
        why = self.guard.refusal(words)
        if why:
            self.refuse(shown, why, who)
            return why
        self.record.add(who, {"text": shown + "\r\n"})
        self.guard.sent(words)
        self.give(wire.text(words + "\r\n"), wire.text(shown + "\r\n"))
        return ""

    def passes(self, words):
        return "" if self.guard.why_not(words) else "this line would pass: %s" % self.guard.shown(words)

    def status(self):
        present = self.guard.attended()
        return {"client": "connected" if self.client else "not connected", "mume": "connected" if self.upstream else "not connected",
                "mume_silent_s": round(time.monotonic() - self.heard_at) if self.upstream else 0,
                "phase": self.guard.phase, "refused": self.refused, "attended": present["character"] if present else "",
                "attended_minutes_left": round((present.get("until", time.time()) - time.time()) / 60, 1) if present else 0}

    def play(self, action, value):
        return "MUME itself is on the other end: stand-in actions work only with the stand-in"

    async def close(self):
        if self.upstream is not None:
            self.upstream.close()
            self.upstream = None
