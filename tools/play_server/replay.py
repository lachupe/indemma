from __future__ import annotations

import asyncio
import math
import os
import shlex

from tools.play_server import wire

DEFAULT_SPEED = 1.0
DEFAULT_CAP = 0.5


def parse_args(value):
    raw = value.strip()
    if not raw:
        raise ValueError("world replay FILE [speed=N] [cap=S]")
    if os.path.isfile(raw):
        return raw, DEFAULT_SPEED, DEFAULT_CAP
    tokens = shlex.split(raw)
    path, speed, cap = "", DEFAULT_SPEED, DEFAULT_CAP
    for token in tokens:
        if token.startswith("speed="):
            speed = _parse_speed(token[6:].strip())
        elif token.startswith("cap="):
            cap = _parse_cap(token[4:].strip())
        elif not path:
            path = token
        else:
            raise ValueError("unexpected replay option: %s" % token)
    if not path:
        raise ValueError("world replay FILE [speed=N] [cap=S]")
    return path, speed, cap


def _parse_speed(raw):
    if raw.lower() == "instant":
        return 0.0
    try:
        value = float(raw)
    except ValueError:
        raise ValueError("bad speed: %s" % raw) from None
    if not math.isfinite(value) or value < 0:
        raise ValueError("speed must be >= 0 or instant")
    return value


def _parse_cap(raw):
    try:
        value = float(raw)
    except ValueError:
        raise ValueError("bad cap: %s" % raw) from None
    if not math.isfinite(value) or value < 0:
        raise ValueError("cap must be >= 0")
    return value


def is_mov(path):
    if path.lower().endswith(".mov"):
        return True
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            had_nul = line.startswith("\x00")
            raw = line.lstrip("\x00").rstrip("\r\n")
            if not raw:
                continue
            if raw.lstrip().startswith("{"):
                return False
            if raw in ("line", "prompt") or raw.startswith(("sleep ", "line ", "prompt ")):
                return True
            if had_nul:
                continue
            return False
    return False


def parse_mov_line(raw_line):
    had_nul = raw_line.startswith("\x00")
    raw = raw_line.lstrip("\x00").rstrip("\r\n")
    if not raw:
        return None
    if raw.startswith("line "):
        return "line", raw[5:]
    if raw == "line":
        return "line", ""
    if raw.startswith("prompt "):
        return "prompt", raw[7:]
    if raw == "prompt":
        return "prompt", ""
    if raw.startswith("sleep "):
        try:
            ms = int(raw[6:].strip())
        except ValueError:
            if had_nul:
                return None
            raise ValueError("bad sleep duration: %r" % raw[6:]) from None
        if ms < 0:
            raise ValueError("negative sleep duration: %d" % ms)
        return "sleep", ms
    if had_nul:
        return None
    raise ValueError("unknown .mov line: %r" % raw[:80])


def parse_mov(path):
    events = []
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            event = parse_mov_line(line)
            if event is not None:
                events.append(event)
    return events


def delay_seconds(ms, speed, cap):
    if ms <= 0 or speed == 0 or cap == 0:
        return 0.0
    return min((ms / 1000.0) / speed, cap)


def encode_event(verb, payload):
    if verb == "line":
        return wire.text(payload + "\r\n")
    if verb == "prompt":
        return wire.text(payload) + bytes([wire.IAC, wire.GA])
    return b""


async def run_mov(session, events, speed=DEFAULT_SPEED, cap=DEFAULT_CAP):
    for verb, payload in events:
        if session.state == "gone" or session.writer.is_closing():
            return
        if verb == "sleep":
            wait = delay_seconds(payload, speed, cap)
            await asyncio.sleep(wait if wait > 0 else 0)
            continue
        data = encode_event(verb, payload)
        if data:
            session.write(data)
            try:
                await session.writer.drain()
            except (ConnectionError, OSError):
                return
