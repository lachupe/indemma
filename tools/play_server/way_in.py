from __future__ import annotations

import asyncio
import json
import socket

from tools.play_server import wire

HOST = "127.0.0.1"
ASK, ANSWER, FLOW, WIRE, READY = "Indemma.Do", "Indemma.Answer", "Indemma.Flow", "Indemma.Wire", "Indemma.Ready"
CHUNK = 1 << 20
ANSWER_MOST = 1 << 26
ASK_MOST = 1 << 20


def free_port():
    with socket.socket() as one:
        one.bind((HOST, 0))
        return one.getsockname()[1]


class WayIn:
    def __init__(self, reader, writer):
        self.reader, self.writer, self.split = reader, writer, wire.Splitter(ANSWER_MOST)
        writer.write(wire.option(wire.DO, wire.GMCP))

    def ask(self, number, word, rest=""):
        asked = wire.gmcp(ASK, {"id": number, "word": word, "rest": rest})
        if len(asked) >= ASK_MOST:
            raise ValueError("the game reads no command of over %d bytes" % ASK_MOST)
        self.writer.write(asked)

    async def told(self):
        while True:
            data = await self.reader.read(CHUNK)
            if not data:
                return
            for kind, value in self.split.feed(data):
                if kind == "block" and value[0] == wire.GMCP:
                    package, payload = wire.package_of(value[1])
                    yield package, json.loads(payload)

    def close(self):
        self.writer.close()


async def reach(port, waits):
    while True:
        try:
            return WayIn(*await asyncio.open_connection(HOST, port))
        except OSError:
            if not waits():
                return None
            await asyncio.sleep(0.2)
