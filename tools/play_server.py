#!/usr/bin/env python3
from __future__ import annotations

import argparse
import asyncio
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path = [p for p in sys.path if os.path.abspath(p or ".") != os.path.dirname(os.path.abspath(__file__))]
from tools.play_server import attendance, front, plans, server  # noqa: E402


def main(words=None):
    parser = argparse.ArgumentParser(description="Play tests of Indemma against a stand-in MUME, or the real one with its player there.",
                                     epilog=front.HELP, formatter_class=argparse.RawDescriptionHelpFormatter)
    actions = parser.add_subparsers(dest="action", required=True)
    for name in ("start", "serve"):
        one = actions.add_parser(name)
        one.add_argument("--name", default="play")
        one.add_argument("--world", choices=server.WORLDS + ((server.JOINED,) if name == "serve" else ()), default="stand-in")
        one.add_argument("--pictures", action="store_true")
        one.add_argument("--size", default="1600x900")
        if name == "serve":
            one.add_argument("--folder", required=True)
            one.add_argument("--port", type=int, default=0)
    one = actions.add_parser("join", help="look into the game the player runs, its setting Let another client connect on")
    one.add_argument("--port", type=int, default=0, help="the port of that setting (4242)")
    one.add_argument("--name", default="joined")
    one = actions.add_parser("do")
    one.add_argument("--name", default="play")
    one.add_argument("commands", nargs="+")
    one = actions.add_parser("log")
    one.add_argument("--name", default="play")
    one.add_argument("--from", dest="who", default="")
    one.add_argument("--raw", action="store_true", help="every line as recorded: telnet, packages, payloads")
    actions.add_parser("plans")
    one = actions.add_parser("plan")
    one.add_argument("plan")
    one = actions.add_parser("check")
    one.add_argument("plan", nargs="?", default="whole-session")
    one.add_argument("--name", default="")
    one.add_argument("--pictures", action="store_true")
    one = actions.add_parser("attend")
    one.add_argument("--character", required=True)
    one.add_argument("--minutes", type=int, default=30)
    one.add_argument("--allow", default="")
    one.add_argument("--name", default=attendance.SESSION)
    actions.add_parser("leave")
    actions.add_parser("mcp")
    given = parser.parse_args(words)
    if given.action == "start":
        answer = front.start(given.name, given.world, given.pictures, given.size)
        print(json.dumps(answer, ensure_ascii=False, indent=1))
        return 0 if answer["ok"] else 1
    if given.action == "join":
        answer = front.join(given.name, port=given.port)
        print(json.dumps(answer, ensure_ascii=False, indent=1))
        return 0 if answer["ok"] else 1
    if given.action == "serve":
        login = os.path.join(front.storage(), "play-test", "login.env")
        asyncio.run(server.serve(server.PlayServer(given.name, given.world, given.folder, given.pictures, given.size, login, port=given.port)))
        return 0
    if given.action == "do":
        answers = front.do(given.name, given.commands)
        for answer in answers:
            print(json.dumps(answer, ensure_ascii=False))
        return 0 if answers[-1]["ok"] else 1
    if given.action == "log":
        try:
            return front.follow(given.name, given.who, given.raw)
        except KeyboardInterrupt:
            return 0
    if given.action in ("plans", "plan"):
        try:
            for name in plans.names() if given.action == "plans" else [given.plan]:
                plan = plans.read(name)
                print("%s  (%s)\n  asks: %s\n  touches: %s" % (name, plan["world"], plan["asks"], plan["touches"]))
                for number, step in enumerate(plan["steps"] if given.action == "plan" else [], 1):
                    print("  %d. %s\n       %s" % (number, step["step"], "\n       ".join(step["commands"])))
        except plans.PlanError as error:
            print(error)
            return 1
        return 0
    if given.action == "check":
        results = front.check(given.plan, given.name, given.pictures)
        for step, ok, why in results:
            print("%s  %s%s" % ("ok  " if ok else "FAIL", step, ": " + why if why else ""))
        return 0 if all(ok for _, ok, _ in results) else 1
    if given.action == "attend":
        return front.attend(given.character, given.minutes, [w.strip().lower() for w in given.allow.split(",") if w.strip()], given.name)
    if given.action == "leave":
        attendance.clear()
        return 0
    front.mcp()
    return 0


if __name__ == "__main__":
    sys.exit(main())
