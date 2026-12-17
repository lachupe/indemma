#!/usr/bin/env python3
"""Render a picture batch's NAME.txt prompts with the OpenAI image API, one NAME.png each, beside them.

    tools/images/openai_render.py INBOX [--names A,B] [--limit N] [--shapes FILE.json] [--model M] [--quality Q] [--dry]

The key is OPENAI_API_KEY, else the user's settings file openapi_api_platform.key (bake/shared/paths.py user_config).
A picture already rendered is skipped. Each call's usage goes to INBOX/openai-usage.jsonl.
"""
from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from bake.shared import paths  # noqa: E402

ENDPOINT = "https://api.openai.com/v1/images/generations"
KEY_FILE = "openapi_api_platform.key"
SIZES = {"tall": "1024x1536", "frieze": "1536x1024", "centre": "1536x1024", "square": "1024x1024"}


def api_key() -> str:
    key = os.environ.get("OPENAI_API_KEY", "")
    found = paths.user_config(KEY_FILE)
    if not key and os.path.exists(found):
        key = Path(found).read_text(encoding="utf-8").strip()
    if not key:
        sys.exit(f"openai_render.py: no OPENAI_API_KEY and no {KEY_FILE} in the user's settings")
    return key


def shapes_of(path: str | None) -> dict[str, str]:
    if not path:
        return {}
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    return {name: row.get("shape", "square") for name, row in data.get("pictures", {}).items()}


def render(key: str, prompt: str, size: str, model: str, quality: str) -> dict:
    body = json.dumps({"model": model, "prompt": prompt, "size": size, "quality": quality, "n": 1}).encode()
    request = urllib.request.Request(ENDPOINT, data=body, method="POST",
                                     headers={"Authorization": f"Bearer {key}", "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=600) as reply:
        return json.load(reply)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("inbox")
    ap.add_argument("--names", default="")
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--shapes", default="")
    ap.add_argument("--model", default="gpt-image-2")
    ap.add_argument("--quality", default="medium")
    ap.add_argument("--dry", action="store_true")
    args = ap.parse_args(argv)
    inbox = Path(args.inbox)
    shapes = shapes_of(args.shapes)
    wanted = [n for n in args.names.split(",") if n]
    prompts = sorted(inbox.glob("*.txt"))
    if wanted:
        prompts = [p for p in prompts if p.stem in wanted]
    todo = [p for p in prompts if not p.with_suffix(".png").exists()]
    if args.limit:
        todo = todo[:args.limit]
    key = "" if args.dry else api_key()
    for p in todo:
        size = SIZES[shapes.get(p.stem, "square")]
        print(f"{p.stem}: {size} {args.model} {args.quality}", flush=True)
        if args.dry:
            continue
        started = time.time()
        try:
            reply = render(key, p.read_text(encoding="utf-8").strip(), size, args.model, args.quality)
        except urllib.error.HTTPError as error:
            print(f"{p.stem}: refused {error.code}: {error.read().decode(errors='replace')[:300]}", flush=True)
            continue
        p.with_suffix(".png").write_bytes(base64.b64decode(reply["data"][0]["b64_json"]))
        with open(inbox / "openai-usage.jsonl", "a", encoding="utf-8") as log:
            log.write(json.dumps({"name": p.stem, "model": args.model, "quality": args.quality, "size": size,
                                  "seconds": round(time.time() - started, 1), "usage": reply.get("usage", {})}) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
