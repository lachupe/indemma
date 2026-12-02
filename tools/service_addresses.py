#!/usr/bin/env python3
"""The project's web services from data/services.json, the one place they are written (facts row service.addresses).

    python3 tools/service_addresses.py NAME     # prints the address (uploads, releases, releases_repository)
"""
import json
import os
import sys

FILE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "services.json")


def address(name):
    with open(FILE) as handle:
        value = json.load(handle).get(name, "")
    if not value or name.startswith("_"):
        raise KeyError(f"data/services.json has no {name}")
    return value


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    print(address(sys.argv[1]))
