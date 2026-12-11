"""Framing for dependency reports written by forked workers."""
from __future__ import annotations

import contextlib
import hashlib
import json
import os
from threading import local

_FORK = local()


@contextlib.contextmanager
def forking(receipt):
    previous = token()
    _FORK.token = receipt
    try:
        yield
    finally:
        _FORK.token = previous


def token():
    return getattr(_FORK, "token", None)


def inherit():
    inherited = token()
    _FORK.token = None
    return inherited


def append(path, value):
    body = json.dumps(value, separators=(",", ":")).encode()
    frame = hashlib.sha256(body).hexdigest().encode() + b" " + body + b"\n"
    try:
        fd = os.open(path, os.O_WRONLY | os.O_APPEND)
        try:
            return os.write(fd, frame) == len(frame)
        finally:
            os.close(fd)
    except OSError:
        return False


def take(path, offset):
    fd = os.open(path, os.O_RDONLY)
    try:
        os.lseek(fd, offset, os.SEEK_SET)
        data = b"".join(iter(lambda: os.read(fd, 1 << 20), b""))
    finally:
        os.close(fd)
    if not data:
        return offset, []
    if not data.endswith(b"\n"):
        raise ValueError("incomplete dependency report")
    rows = []
    for line in data[:-1].split(b"\n"):
        stamp, sep, body = line.partition(b" ")
        if not sep or hashlib.sha256(body).hexdigest().encode() != stamp:
            raise ValueError("damaged dependency report")
        rows.append(json.loads(body))
    return offset + len(data), rows
