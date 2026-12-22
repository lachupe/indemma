from __future__ import annotations

import contextlib
import json
import os

REFUSED = "this session joined a running game: it has no MUME of its own to make say or do anything"


def folders():
    data = os.environ.get("XDG_DATA_HOME") or os.path.join(os.path.expanduser("~"), ".local", "share")
    games = (os.path.join(data, "indemma"), os.path.join(data, "godot", "app_userdata", "Indemma"))
    return [os.path.join(game, "inspector") for game in games if os.path.isdir(game)]


def call(port, token, answer):
    for folder in folders():
        os.makedirs(folder, mode=0o700, exist_ok=True)
        path = os.path.join(folder, "join.json")
        beside = path + ".new"
        if os.path.exists(beside):
            os.remove(beside)
        with os.fdopen(os.open(beside, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as handle:
            json.dump({"port": port, "token": token, "answer": answer}, handle)
        os.replace(beside, path)


def take_back(token):
    for folder in folders():
        path = os.path.join(folder, "join.json")
        with contextlib.suppress(OSError, ValueError, AttributeError):
            with open(path, encoding="utf-8") as handle:
                own = json.load(handle).get("token") == token
            if own:
                os.remove(path)


class Joined:
    def __init__(self, token):
        self.token = token

    async def serve(self, reader, writer, record):
        writer.close()

    def play(self, action, value):
        return REFUSED

    def line(self, words, who="server"):
        return REFUSED

    async def close(self):
        take_back(self.token)

    def status(self):
        return {"joined": "the player's running game"}
