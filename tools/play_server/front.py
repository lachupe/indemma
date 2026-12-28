from __future__ import annotations

import base64
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import textwrap
import time

from tools import play_story
from tools.play_server import attendance, plans, server

HELP = """The client: ready [SECONDS] | connect | login | enter | send TEXT | typed TEXT | walk ROOM | rooms WORDS | state | log [N] | wait SECONDS
            (a client may first wait for one of the machine's Godot slots: `status` says so, `ready` waits)
Its interface: buttons [WORDS] | press WORDS | click X Y | rclick X Y | key Ctrl+K | type HINT|TEXT | windows | shot NAME
Inside the engine: look [PATH] | set PATH VALUE | call PATH [ARGUMENTS] | engine | follow PATH | unfollow PATH
              (a PATH starts at the game's MapExplorer: readers.vitals.vitals.hp)
The data flow: watch [since=N] [from=mume|core|engine|client|guard|server|test|note] [holds=WORD] [limit=N] | status
              wire [SECONDS] (the bytes as the game heard and sent them, spelled out) | exact (are they the stand-in's, byte for byte?)
              trace WORDS | trace #N | trace byte N (from what is on screen, an entry or a byte: the reads it came in, the original, the
                  packages made from it, the rules and actions, and where it is on the screen) | told WORDS (does the last trace say so?)
              feed PACKAGE JSON (as if the core had made it) | hold | step [N] | go
The screen: placed (each line of MUME's and the tabs it landed in) | lands [2s] TAB[,TAB] WORDS | lands nowhere WORDS
            read [WINDOW] (the words in the open windows) | reads [5s] WINDOW WORDS | lacks [5s] WINDOW WORDS[|WORDS...] (* for all open windows except the console)
Inside: about | errors | frames | dialogs [NAME] | story [SECONDS] | find WORD (a node's name or kind) | moment NAME (keep the last ten minutes) | save NAME
Checks: expect [15s] [from=WHO] PATTERN | is [5s] PATH VALUE | isnt [5s] PATH VALUE | has [5s] PATH WORDS | above [5s] PATH NUMBER
React: react NAME [from=WHO] /PATTERN/ do COMMAND | unreact NAME | reactions | note WORDS
The stand-in: world text WORDS | world split N WORDS (one line in two reads, cut after N bytes) | world gmcp PACKAGE JSON | world person NAME | world room ID | world void | world raw HEX
              world before|ahead|behind COMMAND LINE (spam around the next answer to it: with a prompt of its own, or in the answer's block)
              world drop-link | world replay FILE [speed=N] [cap=S] | world replay-stop
MUME: attended (is the player here?) | refused LINE (would the relay hold it back? nothing is sent) | line TEXT (with the client gone)        The end: stop"""


def storage():
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=server.ROOT, capture_output=True, text=True,
                            check=True).stdout.strip()
    return os.path.join(os.path.dirname(os.path.dirname(common)), "storage")


def request(name, command, timeout=server.READY_S + 60):
    link = socket.socket(socket.AF_UNIX)
    link.settimeout(timeout)
    try:
        link.connect(server.socket_path(name))
    except OSError:
        link.close()
        return {"ok": False, "command": command, "error": "no play server named %s runs here: start it first" % name}
    with link, link.makefile("rwb") as stream:
        stream.write(json.dumps({"command": command}).encode("utf-8") + b"\n")
        stream.flush()
        line = stream.readline()
    return json.loads(line) if line else {"ok": False, "command": command, "error": "the play server closed"}


def start(name, world="stand-in", pictures=False, size="1600x900", port=0):
    if not re.fullmatch(r"[A-Za-z0-9-]{1,60}", name):
        return {"ok": False, "error": "name a session with letters, digits and -"}
    if request(name, "status", 10)["ok"]:
        return {"ok": False, "error": "a play server named %s runs already" % name}
    folder = os.path.join(storage(), "play-server", "%s-%s" % (time.strftime("%Y%m%d-%H%M%S"), name))
    os.makedirs(folder, mode=0o700)
    words = [sys.executable, "-B", os.path.join(server.ROOT, "tools", "play_server.py"), "serve", "--name=" + name, "--world=" + world,
             "--folder=" + folder, "--size=" + size] + (["--pictures"] if pictures else []) + (["--port=%d" % port] if port else [])
    with open(os.path.join(folder, "server.log"), "wb") as log:
        process = subprocess.Popen(words, cwd=server.ROOT, stdin=subprocess.DEVNULL, stdout=log, stderr=log, start_new_session=True)
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline:
        if process.poll() is not None:
            break
        answer = request(name, "status", 10)
        if answer["ok"]:
            return answer
        time.sleep(0.2)
    return {"ok": False, "error": "the play server did not start, see server.log", "folder": folder}


def join(name, seconds=30, port=0):
    began = start(name, server.JOINED, port=port)
    if not began["ok"]:
        return began
    answers = do(name, ["ready %d" % seconds, "about"])
    if not answers[-1]["ok"]:
        request(name, "stop")
    return answers[-1]


def do(name, commands):
    answers = []
    for command in commands:
        answers.append(request(name, command))
        if not answers[-1]["ok"]:
            break
    return answers


def check(plan="whole-session", session="", pictures=False):
    try:
        plan = plans.read(plan)
    except plans.PlanError as error:
        return [("the plan is read", False, str(error))]
    name = session or "check-%d" % os.getpid()
    world = "mume" if plan["world"] == "mume" else "stand-in"
    began = request(name, "status", 10) if session else start(name, world, pictures)
    if not began["ok"]:
        return [("the session runs", False, began["error"])]
    wrong = plans.fits(plan, began["world"])
    if wrong:
        return [("the plan fits the session", False, wrong)]
    try:
        results = plans.run(plan, lambda command: request(name, command), pictures=pictures)
    finally:
        end = {"ok": True} if session else request(name, "stop")
    if not session:
        results.append(("the session stops", end["ok"], end.get("error", "")))
    return results + [("record: " + began["folder"], True, "")]


COLOURS = {"mume": "36", "core": "35", "engine": "32", "client": "33", "server": "33", "guard": "31", "test": "1", "note": "95", "reaction": "95"}


def line_of(entry, colour=True):
    rest = {k: v for k, v in entry.items() if k not in ("n", "t", "from", "changed", "wire", "after", "made", "did", "lines")}
    words = rest.get("text") or rest.get("test") or rest.get("note") or ""
    if "gmcp" in rest or rest.get("package"):
        words = "%s %s" % (rest.get("gmcp") or rest["package"], rest.get("payload", ""))
        words += "  [dropped: %s]" % rest.get("why", "") if rest.get("kept") is False else ""
    words = words or (json.dumps(rest, ensure_ascii=False) if rest else "by itself")
    words = "".join(c if c.isprintable() or c == "\n" else " " for c in words).strip()
    rows = [words] + ["  %s: %s -> %s" % (path, json.dumps(was, ensure_ascii=False), json.dumps(now, ensure_ascii=False))
                      for path, (was, now) in entry.get("changed", {}).items()]
    head = "%s %-8s " % (time.strftime("%H:%M:%S", time.localtime(entry["t"])), entry["from"])
    text = head + "\n".join(rows).replace("\n", "\n" + " " * len(head))
    return "\033[%sm%s\033[0m" % (COLOURS.get(entry["from"], "0"), text) if colour else text


LOOKS = {"mume": "", "sent": "33;1", "game": "32", "dropped": "31", "blocked": "31;1", "test": "1", "passed": "32;1", "failed": "31;1", "session": "2", "note": "95"}


def told(entry, before="", colour=True, width=100):
    one = play_story.told(entry)
    if one is None:
        return "", before
    clock = time.strftime("%H:%M:%S", time.localtime(entry["t"]))
    rows = []
    for line in one["text"].split("\n"):
        rows += textwrap.wrap(line, max(30, width - 19), subsequent_indent="  ", drop_whitespace=True) or [""]
    look = LOOKS[one["kind"]] if colour else ""
    out = []
    for number, row in enumerate(rows):
        head = "%-8s  %-8s " % (clock if number == 0 and clock != before else "", one["label"] if number == 0 else "")
        out.append(("\033[2m%s\033[0m" % head if colour else head) + ("\033[%sm%s\033[0m" % (look, row) if look else row))
    return "\n".join(out), clock


def follow(name, who="", raw=False):
    since, clock, colour = 0, "", sys.stdout.isatty()
    while True:
        answer = request(name, "watch since=%d limit=500%s" % (since, " from=" + who if who else ""), 10)
        if not answer["ok"]:
            print(answer["error"])
            return 0 if since else 1
        for entry in answer["lines"]:
            if raw or who:
                print(line_of(entry, colour), flush=True)
                continue
            words, clock = told(entry, clock, colour, shutil.get_terminal_size((100, 40)).columns)
            if words:
                print(words, flush=True)
        since = answer["lines"][-1]["n"] if answer["lines"] else since
        time.sleep(0.4)


def tool(name, words, properties, required=()):
    return {"name": name, "description": words, "inputSchema": {"type": "object", "properties": properties, "required": list(required)}}


SESSION = {"type": "string", "description": "the session's name, `play` unless several run"}
TOOLS = [
    tool("play_start", "Start Indemma off screen with a play server. world=stand-in is a MUME of our own on this machine and needs nobody. "
         "world=mume connects to the real MUME: it only looks at the greeting until the player attends in their own terminal.",
         {"session": SESSION, "world": {"type": "string", "enum": list(server.WORLDS)}, "pictures": {"type": "boolean"},
          "size": {"type": "string"}}),
    tool("play_join", "Look into the game the player is running now: needs its setting Let another client connect (Settings, Connection & Proxy) and its port (4242 as shipped). Send, press, set, call, feed and hold act in "
         "the player's game and as their character: do it only while they are there and asked for it. Then use play_do with session=joined.", {"port": {"type": "integer"}}),
    tool("play_do", "Run commands in order, stopping at the first that fails.\n" + HELP,
         {"session": SESSION, "commands": {"type": "array", "items": {"type": "string"}}}, ["commands"]),
    tool("play_picture", "Take a picture of the game window and return it.", {"session": SESSION, "name": {"type": "string"}}, ["name"]),
    tool("play_plans", "List the test plans: what each asks, where it plays, what it touches and its steps.", {}),
    tool("play_check", "Run a test plan step by step and say what passed. Without a session it starts and stops its own.",
         {"plan": {"type": "string"}, "session": SESSION, "pictures": {"type": "boolean"}}),
    tool("play_stop", "Stop the session.", {"session": SESSION}),
]


def call(name, given):
    session = str(given.get("session") or "play")
    if name == "play_start":
        answer = start(session, given.get("world", "stand-in"), bool(given.get("pictures")), given.get("size", "1600x900"))
        return [words_of(answer)], not answer["ok"]
    if name == "play_join":
        answer = join("joined", port=int(given.get("port") or 0))
        return [words_of(answer)], not answer["ok"]
    if name == "play_do":
        answers = do(session, [str(c) for c in given.get("commands", [])])
        return [words_of(answers)], bool(answers) and not answers[-1]["ok"]
    if name == "play_picture":
        answer = request(session, "shot " + str(given.get("name", "")))
        if not answer["ok"]:
            return [words_of(answer)], True
        with open(answer["picture"], "rb") as handle:
            return [{"type": "image", "data": base64.b64encode(handle.read()).decode("ascii"), "mimeType": "image/png"}, words_of(answer)], False
    if name == "play_plans":
        return [words_of([plans.read(one) for one in plans.names()])], False
    if name == "play_check":
        results = check(str(given.get("plan") or "whole-session"), str(given.get("session") or ""), bool(given.get("pictures")))
        return [words_of([{"step": w, "ok": ok, "why": why} for w, ok, why in results])], not all(ok for _, ok, _ in results)
    if name == "play_stop":
        answer = request(session, "stop")
        return [words_of(answer)], not answer["ok"]
    raise KeyError(name)


def words_of(value):
    return {"type": "text", "text": json.dumps(value, ensure_ascii=False, indent=1)}


def mcp(source=None, sink=None):
    source, sink = source or sys.stdin, sink or sys.stdout
    for line in source:
        if not line.strip():
            continue
        try:
            message = json.loads(line)
        except ValueError:
            reply(sink, None, error={"code": -32700, "message": "not JSON"})
            continue
        method, number, given = message.get("method", ""), message.get("id"), message.get("params") or {}
        if number is None:
            continue
        if method == "initialize":
            reply(sink, number, {"protocolVersion": given.get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}},
                                 "serverInfo": {"name": "indemma-play", "version": "1"}})
        elif method == "ping":
            reply(sink, number, {})
        elif method == "tools/list":
            reply(sink, number, {"tools": TOOLS})
        elif method == "tools/call":
            try:
                content, wrong = call(given.get("name", ""), given.get("arguments") or {})
                reply(sink, number, {"content": content, "isError": wrong})
            except KeyError:
                reply(sink, number, error={"code": -32602, "message": "no tool %s" % given.get("name")})
            except (OSError, ValueError, subprocess.SubprocessError) as error:
                reply(sink, number, {"content": [words_of({"error": str(error)})], "isError": True})
        else:
            reply(sink, number, error={"code": -32601, "message": "no method %s" % method})


def reply(sink, number, result=None, error=None):
    sink.write(json.dumps({"jsonrpc": "2.0", "id": number, **({"error": error} if error else {"result": result})}, ensure_ascii=False) + "\n")
    sink.flush()


def attend(character, minutes, allow, session):
    why = attendance.ask(character, minutes, allow, session)
    print(why or "Attended for %d minutes. `tools/play_server.py leave` ends it." % minutes)
    return 1 if why else 0
