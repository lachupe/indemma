"""Report existing marked info replies in an Indemma all-log without printing commands."""

import argparse
import json
from pathlib import Path


def sequence(value):
    if isinstance(value, float) and value.is_integer():
        value = int(value)
    return value if type(value) is int and 0 < value < 2**53 else 0


def checkpoints(lines):
    pending = None
    for line in lines:
        fields = line.split(maxsplit=3)
        if len(fields) < 3:
            continue
        stamp, channel, label = fields[:3]
        if channel == "#" and label in {"link", "all-log"}:
            pending = None
        request = channel == "#" and label == "vital-request"
        if not request and (channel, label) != ("gmcp", "MMapper.Input.Reply"):
            continue
        if len(fields) < 4:
            continue
        try:
            body = json.loads(fields[3])
        except ValueError:
            continue
        if not isinstance(body, dict):
            continue
        key = body.get("id")
        if request:
            pending = None
            if (isinstance(key, str) and key.startswith("sheet-") and body.get("marked") is True
                    and body.get("verb") == "info" and body.get("auto") is True):
                pending = key
            continue
        if pending is None or key != pending:
            continue
        pending = None
        marker, last = sequence(body.get("checkpoint")), sequence(body.get("wireThrough"))
        if (body.get("complete") is True and body.get("paged") is False
                and body.get("text") == "info" and body.get("status") == "done"
                and isinstance(body.get("sheet"), dict) and body["sheet"]
                and 0 < marker <= last):
            yield stamp, marker, last - marker


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+", type=Path, help="all-log parts in time order")
    args = parser.parse_args()

    def records():
        for path in args.logs:
            with path.open(encoding="utf-8", errors="replace") as stream:
                yield from stream

    found = False
    for stamp, marker, later in checkpoints(records()):
        found = True
        print(f"{stamp}  MUME reached marker {marker}  |  {later} later tracked sends at reply time")
    if not found:
        print("No verified checkpoints in this capture.")


if __name__ == "__main__":
    main()
