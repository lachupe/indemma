from __future__ import annotations

REFUSED = "this session joined a running game: it has no MUME of its own to make say or do anything"


class Joined:
    async def serve(self, reader, writer, record):
        writer.close()

    def play(self, action, value):
        return REFUSED

    def line(self, words, who="server"):
        return REFUSED

    async def close(self):
        return

    def status(self):
        return {"joined": "the player's running game"}
