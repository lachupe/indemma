from __future__ import annotations

import html
import json
import os
import re
import time

IAC, DONT, DO, WONT, WILL, SB, GA, SE = 255, 254, 253, 252, 251, 250, 249, 240
ECHO, TTYPE, NAWS, NEW_ENVIRON, CHARSET, MSSP, MCCP2, GMCP = 1, 24, 31, 39, 42, 70, 86, 201
NEGOTIATE = (DO, DONT, WILL, WONT)
MAX_PENDING = 1 << 20


class WireError(ValueError):
    pass


class Splitter:
    def __init__(self, most=MAX_PENDING):
        self.pending, self.most = b"", most

    def feed(self, data):
        buf = self.pending + data
        out, text, at = [], bytearray(), 0

        def flush():
            if text:
                out.append(("text", bytes(text)))
                text.clear()

        while at < len(buf):
            byte = buf[at]
            if byte != IAC:
                end = buf.find(b"\xff", at)
                end = len(buf) if end < 0 else end
                text += buf[at:end]
                at = end
                continue
            if at + 1 >= len(buf):
                break
            verb = buf[at + 1]
            if verb == IAC:
                text.append(IAC)
                at += 2
            elif verb in NEGOTIATE:
                if at + 2 >= len(buf):
                    break
                flush()
                out.append(("option", (verb, buf[at + 2])))
                at += 3
            elif verb == SB:
                end = _end_of_block(buf, at + 2)
                if end < 0:
                    break
                flush()
                body = buf[at + 2:end].replace(b"\xff\xff", b"\xff")
                out.append(("block", (body[0], body[1:]) if body else (0, b"")))
                at = end + 2
            else:
                flush()
                out.append(("command", verb))
                at += 2
        flush()
        self.pending = buf[at:]
        if len(self.pending) > self.most:
            raise WireError("a telnet block of over %d bytes never ended" % self.most)
        return out


def _end_of_block(buf, at):
    while True:
        at = buf.find(b"\xff", at)
        if at < 0 or at + 1 >= len(buf):
            return -1
        if buf[at + 1] == SE:
            return at
        at += 2


def option(verb, code):
    return bytes([IAC, verb, code])


def block(code, body):
    return bytes([IAC, SB, code]) + body.replace(b"\xff", b"\xff\xff") + bytes([IAC, SE])


def gmcp(package, payload=None):
    text = package if payload is None else "%s %s" % (package, json.dumps(payload, ensure_ascii=False, separators=(",", ":")))
    return block(GMCP, text.encode("utf-8"))


def text(words):
    return words.encode("utf-8").replace(b"\xff", b"\xff\xff")


def plain(words):
    return html.unescape(re.sub(r"\x1b\[[0-9;]*[A-Za-z]|<[^<>]*>", "", words))


def encode(kind, value):
    if kind == "text":
        return value.replace(b"\xff", b"\xff\xff")
    if kind == "option":
        return option(*value)
    if kind == "block":
        return block(*value)
    return bytes([IAC, value])


def package_of(body):
    words = body.decode("utf-8", "replace")
    name, _, payload = words.partition(" ")
    return name, payload.strip()


OPTION_NAMES = {ECHO: "ECHO", TTYPE: "TTYPE", NAWS: "NAWS", NEW_ENVIRON: "NEW-ENVIRON", CHARSET: "CHARSET", MSSP: "MSSP",
                MCCP2: "MCCP2", GMCP: "GMCP"}
VERB_NAMES = {DO: "DO", DONT: "DONT", WILL: "WILL", WONT: "WONT"}


def describe(kind, value):
    if kind == "text":
        return {"text": value.decode("utf-8", "replace")}
    if kind == "option":
        return {"telnet": "%s %s" % (VERB_NAMES[value[0]], OPTION_NAMES.get(value[1], value[1]))}
    if kind == "block":
        if value[0] == GMCP:
            name, payload = package_of(value[1])
            return {"gmcp": name, "payload": payload}
        return {"telnet": "SB %s" % OPTION_NAMES.get(value[0], value[0]), "bytes": len(value[1])}
    return {"telnet": "GA" if value == GA else "command %d" % value}


class Record:
    KEEP = 4000

    def __init__(self, path=None, exact=None):
        self.entries, self.count, self.path, self.listener = [], 0, path, None
        self.exact = exact
        self.handle = None
        if path:
            self.handle = os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8")

    def add(self, who, fields):
        self.count += 1
        entry = {"n": self.count, "t": round(time.time(), 3), "from": who, **fields}
        self.entries.append(entry)
        if len(self.entries) > self.KEEP:
            del self.entries[:len(self.entries) - self.KEEP]
        if self.handle:
            self.handle.write(json.dumps(entry, ensure_ascii=False) + "\n")
            self.handle.flush()
        if self.listener:
            self.listener(entry)
        return entry

    def connected(self):
        if self.exact:
            self.exact.connected()

    def passed(self, way, data, shown=None):
        if self.exact:
            self.exact.add(way, data, shown)

    def since(self, number, limit=200, who="", holds=""):
        found = [e for e in self.entries if e["n"] > number and (not who or e["from"] == who)
                 and (not holds or holds.lower() in json.dumps(e, ensure_ascii=False).lower())]
        return found[:limit]

    def close(self):
        if self.handle:
            self.handle.close()
            self.handle = None
        if self.exact:
            self.exact.close()
