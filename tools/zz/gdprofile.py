#!/usr/bin/env python3
"""Every GDScript function's calls and time, read from Godot's own script profiler over its debug connection.

    gdprofile.py PORT STEM [--parts=stand,walk] [--seconds=N]

Waits for a game started with --remote-debug tcp://127.0.0.1:PORT and lets it run. For each part in turn it waits
for the file STEM-PART.start, profiles N seconds and writes STEM-PART.json.
"""
import json
import os
import socket
import struct
import sys
import time


class Reader:
    def __init__(self, data):
        self.data, self.at = data, 0

    def take(self, form):
        size = struct.calcsize(form)
        value = struct.unpack_from("<" + form, self.data, self.at)
        self.at += size
        return value if len(value) > 1 else value[0]

    def text(self):
        size = self.take("I")
        raw = self.data[self.at:self.at + size]
        self.at += (size + 3) // 4 * 4
        return raw.decode("utf-8", "replace")

    def value(self):
        head = self.take("I")
        kind, wide = head & 0xFF, bool(head >> 16 & 1)
        if kind == 0:
            return None
        if kind == 1:
            return bool(self.take("I"))
        if kind == 2:
            return self.take("q" if wide else "i")
        if kind == 3:
            return self.take("d" if wide else "f")
        if kind in (4, 21):
            return self.text()
        if kind == 5:
            return self.take("dd" if wide else "ff")
        if kind == 6:
            return self.take("ii")
        if kind == 27:
            count = self.take("I") & 0x7FFFFFFF
            return {str(self.value()): self.value() for _ in range(count)}
        if kind == 28:
            if head >> 16 & 3:
                raise ValueError("typed array")
            count = self.take("I") & 0x7FFFFFFF
            return [self.value() for _ in range(count)]
        if kind == 34:
            count = self.take("I")
            return [self.text() for _ in range(count)]
        raise ValueError("variant kind %d" % kind)


    def head(self):
        self.take("I"), self.take("I")
        self.value(), self.value()
        self.take("I"), self.take("I")
        return [self.value() for _ in range(6)]


def pack(value):
    if isinstance(value, bool):
        return struct.pack("<II", 1, value)
    if isinstance(value, int):
        return struct.pack("<Ii", 2, value)
    if isinstance(value, str):
        raw = value.encode()
        return struct.pack("<II", 4, len(raw)) + raw + b"\0" * (-len(raw) % 4)
    return struct.pack("<II", 28, len(value)) + b"".join(pack(each) for each in value)


class Game:
    def __init__(self, link):
        self.link, self.held, self.main = link, b"", 1

    def send(self, word, data):
        body = pack([word, self.main, data])
        self.link.sendall(struct.pack("<I", len(body)) + body)

    def messages(self, wait):
        self.link.settimeout(wait)
        try:
            more = self.link.recv(1 << 20)
            if not more:
                raise SystemExit("the game closed the connection")
            self.held += more
        except TimeoutError:
            return
        held, at = self.held, 0
        whole = []
        while len(held) >= at + 4:
            size = struct.unpack_from("<I", held, at)[0]
            if len(held) < at + 4 + size:
                break
            whole.append(held[at + 4:at + 4 + size])
            at += 4 + size
        self.held = held[at:]
        for body in whole:
            if b"servers:profile_frame" in body[:64]:
                yield ["servers:profile_frame", 0, body]
                continue
            if b"performance:profile_frame" in body[:64]:
                continue
            try:
                yield Reader(body).value()
            except (ValueError, struct.error) as fault:
                yield ["unread", 0, [str(fault)]]


def main():
    given = dict(each[2:].split("=", 1) for each in sys.argv[3:] if each.startswith("--"))
    port, stem, seconds = int(sys.argv[1]), sys.argv[2], float(given.get("seconds", 20))
    parts = given.get("parts", "all").split(",")
    door = socket.create_server(("127.0.0.1", port))
    print("listening", flush=True)
    link, _ = door.accept()
    game, names, frames, seen = Game(link), {}, [], {}
    began, ended = 0.0, 0.0
    while True:
        for told in game.messages(0.2):
            word, thread, data = told[0], told[1], told[2]
            seen[word] = seen.get(word, 0) + 1
            if word == "set_pid":
                game.main = thread
                game.send("set_ignore_error_breaks", [True])
                game.send("set_skip_breakpoints", [True])
                print("connected", data, "main thread", thread, flush=True)
            elif word == "debug_enter":
                print("stopped:", str(data)[:300], flush=True)
                game.link.sendall(b"".join([(lambda body: struct.pack("<I", len(body)) + body)(pack(["continue", thread, []]))]))
            elif word == "servers:function_signature":
                names[data[1]] = data[0]
            elif word == "servers:profile_frame":
                frames.append(Reader(data).head())
            elif word == "servers:profile_total":
                keep("%s-%s.json" % (stem, parts[0]), data, names, frames, began, ended, seen)
                parts, frames, began, ended = parts[1:], [], 0.0, 0.0
                if not parts:
                    return
            elif word == "unread":
                print("unread", data, flush=True)
        now = time.time()
        if not began and os.path.exists("%s-%s.start" % (stem, parts[0])) and seen.get("set_pid"):
            began = now
            game.send("profiler:servers", [True, [8000, False]])
            print("profiling", flush=True)
        if began and not ended and now - began >= seconds:
            ended = now
            game.send("profiler:servers", [False])


def keep(out, data, names, frames, began, ended, seen):
    at = 6
    servers = {}
    for _ in range(data[at]):
        name, count = data[at + 1], data[at + 2]
        servers[name] = data[at + 3:at + 3 + count]
        at += 2 + count
    at += 1
    count = data[at]
    rows = []
    for k in range(at + 1, at + 1 + count, 5):
        sig, calls, own, total, native = data[k:k + 5]
        rows.append({"what": names.get(sig, str(sig)), "calls": calls, "self_ms": own * 1000, "total_ms": total * 1000})
    rows.sort(key=lambda row: -row["self_ms"])
    with open(out, "w") as file:
        json.dump({"seconds": ended - began, "frames": len(frames), "frame": frames, "servers": servers, "seen": seen, "rows": rows}, file)
    print("kept %d functions of %d frames in %.1f s" % (len(rows), len(frames), ended - began), flush=True)


main()
