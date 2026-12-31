from __future__ import annotations

import asyncio
import base64
import collections
import contextlib
import json
import os
import re
import secrets
import signal
import time

from bake.shared import paths
from tools import play_story
from tools.play_server import attendance, exact, joined, stand_in, way_in, wire
from tools.play_server.reactions import Reactions
from tools.play_server.relay import Relay

ROOT = paths.ROOT
WORLDS = ("stand-in", "mume")
JOINED = "joined"
IDLE_S = 1800
CLIENT_LIMIT_S = 900
READY_S = 3600
WATCH_S = 5
GAME_PORT = 4242
NO_UPLOADS = "http://127.0.0.1:9"
FIRST = -1
COMMAND_S = 240
EXACT_S = 5
LINE_LIMIT = 1 << 26
READING = ("state", "look", "engine", "log", "read", "reads", "lacks", "placed", "lands", "is", "isnt", "has", "above", "buttons", "windows", "find", "shot", "wait", "follow", "unfollow", "about", "errors", "frames", "dialogs", "story", "moment", "save", "rooms", "wire", "trace", "told", "exact")
NOBODY = "nobody attends: the player types `tools/play_server.py attend --character=NAME` in their own terminal first"


def socket_path(name):
    return os.path.join(attendance.folder(), name + ".sock")


class PlayError(RuntimeError):
    pass


def client_environment(given, token):
    return {"INDEMMA_FINDS_URL": NO_UPLOADS, **given, "INDEMMA_PLAY_TOKEN": token, "INDEMMA_NO_PING": "1"}


class PlayServer:
    def __init__(self, name, world, folder, pictures=False, size="1600x900", login_file="", upstream=None, client=True, port=0):
        self.name, self.folder, self.pictures, self.size, self.client = name, folder, pictures, size, client
        self.world = world
        self.login_file = login_file
        self.token = secrets.token_hex(16)
        self.drive_port = port or (GAME_PORT if world == JOINED else way_in.free_port())
        self.record = wire.Record(os.path.join(folder, "wire.jsonl"), exact.Exact(os.path.join(folder, "bytes.jsonl")))
        self.in_game = exact.Exact(os.path.join(folder, "bytes-game.jsonl"))
        self.splits = {}
        self.upstream = upstream or (Relay(session=name) if world == "mume" else joined.Joined() if world == JOINED else stand_in.StandIn(os.path.join(ROOT, "data", "map")))
        self.traced = []
        self.process, self.driver, self.waiting, self.number = None, None, {}, 0
        self.ready, self.stopped = asyncio.Event(), asyncio.Event()
        self.stop_lock = asyncio.Lock()
        self.ready_at = None
        self.problem = ""
        self.reactions = Reactions(live=world != "stand-in")
        self.heard, self.last_heard = {}, 0
        self.record.listener = self.hear
        self.mark, self.touched, self.asked_to_end = 0, time.monotonic(), False
        self.answering = 0
        self.turn = asyncio.Lock()
        self.tasks = set()

    async def open(self):
        self.game = await asyncio.start_server(self.on_game, "127.0.0.1", 0)
        path = socket_path(self.name)
        if os.path.exists(path):
            os.remove(path)
        self.control = await asyncio.start_unix_server(self.on_control, path, limit=LINE_LIMIT)
        os.chmod(path, 0o600)
        self.game_port = self.game.sockets[0].getsockname()[1]
        if self.world == JOINED:
            self.spawn(self.visit_game())
        elif self.client:
            await self.launch()
            self.spawn(self.visit_game())
        self.spawn(self.watch_idle())

    def spawn(self, work):
        task = asyncio.create_task(work)
        self.tasks.add(task)
        task.add_done_callback(self.tasks.discard)
        return task

    def hear(self, entry):
        if entry["from"] == "mume":
            self.last_heard = entry["n"]
            if "gmcp" in entry:
                self.heard.setdefault(entry["gmcp"], collections.deque(maxlen=64)).append((entry["n"], entry["payload"]))
        for name, command in self.reactions.due(entry):
            self.spawn(self.react(name, command))

    async def react(self, name, command):
        answer = await self.answer({"command": command}, by_reaction=True)
        self.record.add("reaction", {"reaction": name, **answer})

    def flowed(self, told):
        who = told.pop("from", "core")
        told.pop("n", None)
        told.pop("t", None)
        if who in ("client", "frame") or self.world == JOINED:
            if who != "client" or self.world == JOINED:
                self.record.add(who, told)
            return
        if not told.get("package"):
            self.record.add("core" if "why" in told else "engine", told)
            return
        waiting = self.heard.get(told["package"], ())
        for number, payload in list(waiting):
            if payload[:len(told["payload"])] == told["payload"] and not told.get("by_hand"):
                while waiting and waiting[0][0] <= number:
                    waiting.popleft()
                told["wire"] = number
                break
        else:
            told["after"] = self.last_heard
        self.record.add("core", told)

    def wired(self, told):
        self.in_game.keep({key: value for key, value in told.items() if key != "n"})
        if self.world != JOINED or "bytes" not in told:
            return
        way = told["from"]
        if told["at"] == 0 or way not in self.splits:
            self.splits[way] = wire.Splitter()
        try:
            for kind, value in self.splits[way].feed(base64.b64decode(told["bytes"])):
                self.record.add("mume" if way == exact.FROM_MUME else "client", wire.describe(kind, value))
        except wire.WireError as error:
            del self.splits[way]
            self.record.add("server", {"unreadable": "%s; the bytes are in %s" % (error, os.path.basename(self.in_game.path))})

    async def same_bytes(self):
        if self.world != "stand-in":
            raise PlayError("only the stand-in's bytes are the game's own: the relay turns MUME's compression off")
        deadline = time.monotonic() + EXACT_S
        while True:
            told, wrong = exact.compare(self.record.exact.path, self.in_game.path)
            if not wrong:
                return told
            if time.monotonic() > deadline:
                raise PlayError(wrong)
            await asyncio.sleep(0.2)

    async def launch(self):
        login = self.login_file
        if self.world == "stand-in":
            login = os.path.join(self.folder, "login.env")
            with os.fdopen(os.open(login, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as handle:
                handle.write("account=%s\npassword=%s\n" % (stand_in.ACCOUNT, stand_in.PASSWORD))
        script = [*os.environ.get("ENGINE_WORDS", "").split(), "--script", "tools/play_driver.gd", "--", "--map=" + os.path.join(ROOT, "data", "map"), "--no-profile", "--link=embedded", "--mume-host=127.0.0.1",
                  "--mume-port=%d" % self.game_port, "--mume-insecure", "--play-port=%d" % self.drive_port, "--login-file=" + login]
        environment = client_environment(os.environ, self.token)
        limit = self.client_limit() if self.world == "mume" else READY_S + CLIENT_LIMIT_S
        environment["GODOT_SLOT_TIMEOUT"] = environment["INDEMMA_TIMEOUT"] = str(limit)
        environment["GODOT_SLOT_UNCAPPED"] = "1"
        if self.pictures:
            words = ["tools/headless_gpu_run.sh", *([f"--data={os.environ['WARM']}/data", f"--cache={os.environ['WARM']}/cache"] if os.environ.get("WARM") else []), "--out=" + os.path.join(self.folder, "gpu"), "--method=forward_plus", "--gpu=auto",
                     "--size=" + self.size, "--timeout=%d" % limit, "--done=^play_driver: stopped", "--"] + script
        else:
            environment["XDG_DATA_HOME"] = os.path.join(self.folder, "data")
            words = ["./run.sh", "--headless"] + script
        with open(os.path.join(self.folder, "client.log"), "wb") as log:
            self.process = await asyncio.create_subprocess_exec("tools/godot_slot.sh", *words, cwd=ROOT, env=environment, stdout=log,
                                                                stderr=log, stdin=asyncio.subprocess.DEVNULL, start_new_session=True)
        self.spawn(self.watch_client())

    async def watch_client(self):
        code = await self.process.wait()
        self.record.add("server", {"client_ended": code})
        self.driver = None
        self.ready.set()
        self.nobody_answers("the client ended (exit %d), see client.log" % code)

    def client_limit(self):
        return 60 * attendance.LONGEST_MINUTES if self.world == "mume" else CLIENT_LIMIT_S

    def expired(self):
        if self.world == JOINED or self.ready_at is None or self.in_the_game():
            return False
        return time.monotonic() - self.ready_at > self.client_limit()

    def idle(self):
        if self.answering or self.in_the_game() or self.waiting_for_a_slot():
            self.touched = time.monotonic()
        return time.monotonic() - self.touched > IDLE_S

    async def watch_idle(self):
        while not self.stopped.is_set():
            await asyncio.sleep(WATCH_S)
            if not self.in_the_game():
                self.asked_to_end = False
            if self.idle():
                self.record.add("server", {"stopped": "no command for %d minutes" % (IDLE_S // 60)})
                await self.stop()
            elif self.expired():
                limit = self.client_limit()
                span = "%d minutes" % (limit // 60) if limit >= 60 else "%.2f s" % limit
                self.record.add("server", {"stopped": "client ran for %s since ready" % span})
                await self.stop()

    async def on_game(self, reader, writer):
        self.record.add("server", {"client": "connected"})
        try:
            await self.upstream.serve(reader, writer, self.record)
        except (OSError, TimeoutError, ValueError) as error:
            self.record.add("server", {"error": "%s: %s" % (type(error).__name__, error)})
        finally:
            self.record.add("server", {"client": "disconnected"})
            writer.close()

    async def visit_game(self):
        joining = self.world == JOINED
        way = await way_in.reach(self.drive_port, lambda: not joining and not self.stopped.is_set() and self.process.returncode is None)
        if way is None:
            self.not_let_in("no game lets a client in on port %d: is one running with Settings, Connection & Proxy, Let another client connect?" % self.drive_port)
            return
        if joining:
            way.ask(FIRST, "flow", "all")
            way.ask(FIRST, "about")
        else:
            way.ask(FIRST, "own", self.token)
        self.driver = way
        try:
            async for package, message in way.told():
                self.hear_game(package, message, joining)
        except ConnectionError:
            pass
        except ValueError as error:
            self.record.add("server", {"error": "the game sent what cannot be read: %s" % error})
        way.close()
        self.driver = None
        if not self.ready.is_set():
            self.not_let_in("the game closed the door: another client is connected to it, or it ended")
        if joining:
            self.record.add("server", {"game": "left"})
        self.nobody_answers("the game closed the connection")

    def hear_game(self, package, message, joining):
        if package == way_in.FLOW:
            self.flowed(message)
        elif package == way_in.WIRE:
            self.wired(message)
        elif package == way_in.READY:
            self.let_in(message)
        elif package == way_in.ANSWER and message.get("id") in self.waiting:
            future = self.waiting.pop(message["id"])
            if not future.done():
                future.set_result(message)
        elif package == way_in.ANSWER and joining and "version" in message:
            self.let_in({"problem": "", "about": message})
        elif package == way_in.ANSWER and joining and message.get("no_wire"):
            self.record.add("server", {"no_bytes": message["no_wire"]})

    def let_in(self, message):
        self.record.add("server", {"ready": message})
        self.problem = str(message.get("problem", ""))
        if not self.problem and self.ready_at is None:
            self.ready_at = time.monotonic()
        self.ready.set()

    def not_let_in(self, why):
        if self.ready.is_set() or self.stopped.is_set():
            return
        self.record.add("server", {"error": why})
        self.problem = why
        self.ready.set()

    def nobody_answers(self, why):
        for future in self.waiting.values():
            if not future.done():
                future.set_result({"ok": False, "error": why})

    async def on_control(self, reader, writer):
        try:
            while True:
                line = await reader.readline()
                if not line:
                    return
                answer = await self.answer(json.loads(line))
                writer.write(json.dumps(answer, ensure_ascii=False).encode("utf-8") + b"\n")
                await writer.drain()
        except (ConnectionError, ValueError):
            return
        finally:
            writer.close()

    async def answer(self, request, by_reaction=False):
        command = str(request.get("command", "")).strip()
        if command.partition(" ")[0] in ("watch", "status"):
            try:
                return {"ok": True, "command": command, **await self.do(command)}
            except ValueError as error:
                return {"ok": False, "command": command, "error": str(error)}
        self.touched = time.monotonic()
        self.answering += 1
        try:
            return {"ok": True, "command": command, **await self.do(command, by_reaction)}
        except (PlayError, ValueError) as error:
            return {"ok": False, "command": command, "error": str(error)}
        finally:
            self.answering -= 1
            self.touched = time.monotonic()

    async def do(self, command, by_reaction=False):
        word, _, rest = command.partition(" ")
        start = self.mark if by_reaction or word in READING else self.record.count
        rest = rest.strip()
        if word == "status":
            return self.status()
        if word == "watch":
            return self.watch(rest)
        if word == "expect":
            return await self.expect(rest)
        if word in ("mark", "note"):
            self.record.add("test" if word == "mark" else "note", {"test" if word == "mark" else "note": rest})
            return {}
        if word == "react":
            self.complain(self.reactions.add(rest))
            return {"reactions": self.reactions.told()}
        if word == "unreact":
            self.complain(self.reactions.remove(rest))
            return {"reactions": self.reactions.told()}
        if word == "reactions":
            return {"reactions": self.reactions.told()}
        if word == "attended":
            if self.world == "mume" and self.present() is None:
                raise PlayError(NOBODY)
            return {}
        if word == "exact":
            return await self.same_bytes()
        if word == "told":
            if not any(rest in line for line in self.traced):
                raise PlayError("the last trace does not say '%s': %s" % (rest, " | ".join(self.traced) or "none was asked for"))
            return {}
        if word == "placed":
            return {"placed": self.placed(self.mark)}
        if word == "lands":
            return await self.lands(rest)
        if word == "world":
            action, _, value = rest.partition(" ")
            self.mark = start
            self.complain(self.upstream.play(action, value))
            return {}
        if word == "refused":
            if not isinstance(self.upstream, Relay):
                raise PlayError("only the way to mume.org refuses lines")
            self.complain(self.upstream.passes(rest))
            return {}
        if word == "line":
            self.mark = start
            self.complain(self.upstream.line(rest))
            return {}
        if word == "stop":
            self.refuse_leaving_the_character(rest)
            self.spawn(self.stop())
            return {"folder": self.folder}
        if word == "ready":
            await self.wait_until_ready(int(rest) if rest.isdigit() else READY_S)
            return {}
        present = self.present()
        if word in ("login", "enter") and self.world == JOINED:
            raise PlayError("the player logs in, not a session that joined their game")
        if word in ("login", "enter") and self.world == "mume" and present is None:
            raise PlayError(NOBODY)
        async with self.turn:
            self.mark = start
            if word == "enter":
                name = present["character"] if self.world == "mume" else stand_in.CHARACTER
                return await self.drive_client("send", "play " + name)
            return await self.drive_client(word, rest)

    def present(self):
        return self.upstream.guard.attended() if isinstance(self.upstream, Relay) else None

    def last_client_line(self):
        try:
            with open(os.path.join(self.folder, "client.log"), encoding="utf-8", errors="replace") as handle:
                lines = [line.strip() for line in handle if line.strip()]
        except OSError:
            return ""
        return lines[-1][:200] if lines else ""

    def waiting_for_a_slot(self):
        return self.client and not self.ready.is_set() and self.last_client_line().startswith("godot_slot.sh: waiting")

    async def wait_until_ready(self, seconds):
        if not self.client:
            raise PlayError("this server runs without a client")
        try:
            await asyncio.wait_for(self.ready.wait(), seconds)
        except TimeoutError:
            if self.world == JOINED:
                raise PlayError("the program on port %d gave no answer within %d s: is it the game?" % (self.drive_port, seconds)) from None
            raise PlayError("the client was not ready within %d s: %s" % (seconds, self.last_client_line())) from None
        if self.problem:
            raise PlayError(self.problem)
        if self.driver is None:
            raise PlayError("the game closed the connection" if self.world == JOINED else "the client is not running: %s" % self.last_client_line())

    def complain(self, why):
        if why:
            raise PlayError(why)

    def in_the_game(self):
        return isinstance(self.upstream, Relay) and self.upstream.guard.phase == "playing"

    def told_to_end(self):
        if self.in_the_game() and not self.asked_to_end:
            self.asked_to_end = True
            self.record.add("server", {"kept": "asked to end while the character is in the game: rent first; asked again it ends and leaves it there"})
            return
        self.spawn(self.stop())

    def refuse_leaving_the_character(self, rest):
        if self.in_the_game() and rest != "linkless":
            raise PlayError("the character is still in the game: rent first (or `stop linkless`, which leaves it there)")

    async def drive_client(self, word, rest):
        await self.wait_until_ready(READY_S)
        if word == "shot":
            if not self.pictures and self.world != JOINED:
                raise PlayError("this session draws nothing: start it with --pictures")
            if not re.fullmatch(r"[A-Za-z0-9_-]{1,60}", rest):
                raise PlayError("shot NAME: letters, digits, - and _")
            rest = os.path.join(self.folder, "shots", rest + ".png")
            os.makedirs(os.path.dirname(rest), exist_ok=True)
        self.number += 1
        future = asyncio.get_running_loop().create_future()
        self.waiting[self.number] = future
        self.driver.ask(self.number, word, rest)
        try:
            message = await asyncio.wait_for(future, COMMAND_S)
        except TimeoutError:
            self.waiting.pop(self.number, None)
            raise PlayError("the client did not answer `%s` within %d s" % (word, COMMAND_S)) from None
        if not message.get("ok"):
            raise PlayError(str(message.get("error", "the client refused it")))
        if word == "trace":
            self.traced = message.get("way", [])
        return {k: v for k, v in message.items() if k not in ("id", "ok")}

    def status(self):
        ended = self.process.returncode if self.process else None
        return {"name": self.name, "world": self.world, "folder": self.folder, "pictures": self.pictures, "pid": os.getpid(),
                "client_running": self.process is not None and ended is None, "client_ready": self.driver is not None and self.ready.is_set(),
                "client_says": "" if self.ready.is_set() else self.last_client_line(), "last": self.record.count, "game_port": self.game_port, "other_end": self.upstream.status()}

    def watch(self, rest):
        options = dict(part.partition("=")[::2] for part in rest.split())
        since = int(options["since"]) if options.get("since", "").isdigit() else max(0, self.record.count - 40)
        return {"lines": self.record.since(since, int(options.get("limit") or 200), options.get("from", ""), options.get("holds", "")),
                "last": self.record.count}

    def placed(self, since):
        rows, shown = [], []
        for entry in self.record.entries:
            if entry["n"] <= since:
                continue
            if entry["from"] == "mume" and "text" in entry:
                rows += [{"n": entry["n"], "line": " ".join(line.split()), "tabs": []} for line in play_story.spoken(entry["text"]).split("\n") if line.strip()]
            for tab, lines in entry.get("shown", {}).items():
                shown += [(tab, " ".join(line.split())) for line in lines]
        for tab, line in shown:
            for row in rows:
                if tab not in row["tabs"] and (row["line"] in line or (len(line) > 12 and line in row["line"])):
                    row["tabs"].append(tab)
                    break
        return rows

    async def lands(self, rest):
        found = re.match(r"(?:(\d+)s\s+)?(\S+)\s+(.+)", rest)
        if not found:
            raise PlayError("lands [SECONDSs] TAB[,TAB]|nowhere WORDS")
        wanted = [] if found.group(2) == "nowhere" else sorted(found.group(2).split(","))
        deadline, mark = time.monotonic() + int(found.group(1) or 2), self.mark
        while True:
            rows = [r for r in self.placed(mark) if found.group(3).lower() in r["line"].lower()]
            good = rows and all(sorted(r["tabs"]) == wanted for r in rows)
            if time.monotonic() > deadline or (good and wanted):
                break
            await asyncio.sleep(0.1)
        if not good:
            raise PlayError("'%s' lands in %s, not %s" % (found.group(3), [r["tabs"] or "nowhere" for r in rows] if rows else "no line of MUME's", found.group(2)))
        return {"placed": rows}

    async def expect(self, rest):
        found = re.match(r"(?:(\d+)s\s+)?(?:from=([a-z]+)\s+)?(.+)", rest)
        if not found:
            raise PlayError("expect [SECONDSs] [from=mume|core|engine|client|guard|note] PATTERN")
        who, mark = found.group(2) or "mume", self.mark
        deadline = time.monotonic() + int(found.group(1) or 15)
        try:
            pattern = re.compile(found.group(3), re.IGNORECASE)
        except re.error as error:
            raise PlayError("not a pattern: %s" % error) from None
        while True:
            heard = [e for e in self.record.entries if e["n"] > mark and e["from"] == who]
            text = "".join(e.get("text", "") for e in heard)
            packages = "\n".join("%s %s" % (e["gmcp"], e["payload"]) if "gmcp" in e else json.dumps(e, ensure_ascii=False)
                                 for e in heard if "text" not in e)
            match = pattern.search(text) or pattern.search(wire.plain(text)) or pattern.search(packages)
            if match:
                return {"found": match.group(0)}
            if time.monotonic() > deadline:
                raise PlayError("%s never said /%s/; it said: %s" % ("MUME" if who == "mume" else who, found.group(3), (wire.plain(text) or packages)[-300:] or "nothing"))
            await asyncio.sleep(0.05)

    async def stop(self):
        async with self.stop_lock:
            if self.stopped.is_set():
                return
            async with contextlib.AsyncExitStack() as cleanup:
                cleanup.callback(self.stopped.set)
                cleanup.callback(self.in_game.close)
                cleanup.callback(self.record.close)
                cleanup.callback(self.remove_socket)
                for server in (self.game, self.control):
                    cleanup.callback(server.close)
                cleanup.push_async_callback(self.upstream.close)
                if self.in_the_game():
                    self.record.add("server", {"left": "the character stays in the game without a link"})
                if self.driver is not None:
                    self.driver.ask(0, "stop")
                if self.process is not None and self.process.returncode is None:
                    for delay, number in ((40, signal.SIGTERM), (5, signal.SIGKILL)):
                        try:
                            await asyncio.wait_for(self.process.wait(), delay)
                            return
                        except TimeoutError:
                            if self.process.returncode is None:
                                with contextlib.suppress(ProcessLookupError):
                                    os.killpg(self.process.pid, number)
                    await self.process.wait()

    def remove_socket(self):
        with contextlib.suppress(FileNotFoundError):
            os.remove(socket_path(self.name))


async def serve(server):
    loop = asyncio.get_running_loop()
    for number in (signal.SIGTERM, signal.SIGINT):
        loop.add_signal_handler(number, server.told_to_end)
    await server.open()
    await server.stopped.wait()
