#!/usr/bin/env python3
"""Meshy's REST API for Indemma models: each step sends one task, waits, downloads, and keeps a record.

The how-to is docs/current/assets-and-models.md, "Meshy"; read it before spending credits.

    tools/meshy/meshy.py balance
    tools/meshy/meshy.py image   JOB --prompt "..." [--pose t-pose] [--model nano-banana]        3 credits
    tools/meshy/meshy.py image3d JOB (--image FILE | --from-image) [--polys 3000] [--pose a-pose] [--texture-model meshy-n1]  ~30
    tools/meshy/meshy.py image   JOB --multi --prompt "..."   several views of one object, then:
    tools/meshy/meshy.py multi3d JOB [--polys 3000]           3D from the job's image.png and view*.png (1-4)
    tools/meshy/meshy.py text3d  JOB --body request.json   (tools/meshy/prompt.py makes one)       ~20
    tools/meshy/meshy.py refine  JOB [--texture-prompt "..."]                                      ~10
    tools/meshy/meshy.py retexture JOB (--image-id ID | --from-image) [--model meshy-n1]  the job's mesh, new paint  10
    tools/meshy/meshy.py remesh  JOB --model FILE.glb (--decimate 4 | --polys 6000)   a download, before rig   5
    tools/meshy/meshy.py rig     JOB [--height 1.83]                     humanoid bipeds only      ~5
    tools/meshy/meshy.py outline FILE.glb                                free: the shape, by height

Every paid step takes --dry: it prints the request it would send (the path and the body, pictures and models by file
name) and exits 0, spending nothing and sending nothing (no key is read). Use it before every paid run (skill
indemma-create-models).

JOB is a folder name under the storage root (MESHY_STORE, default <store>/meshy, the store checkout when there is one, else storage/meshy beside the main checkout:
tools/store_paths.py), where every request, task record and download is kept outside git: JOB/image.png, JOB/model.glb, JOB/rigged.glb, and
JOB/tasks.jsonl with one line per task (what was sent, without image data, and what came back). A step that
needs an earlier one reads its task id from there.

Every picture the image step makes is also filed in the picture library (tools/images/img.py, docs/current/assets-and-models.md, "The picture library") under
--image-id, or unsorted/JOB; image3d and multi3d take a library picture by --image-id and note on its record what was
made from it (a picture given by file is matched by its bytes, and filed under unsorted/ if new).

The key is MESHY_API_KEY, else ~/.config/indemma/meshy.env (`export MESHY_API_KEY=...`), else the meshy MCP server's entry in
~/.claude.json; it is never printed.
"""

import argparse
import base64
import json
import os
import struct
import sys
import time
import urllib.error
import urllib.request

BASE = "https://api.meshy.ai/openapi"
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))  # the project, for the package bake
import asset_jobs  # noqa: E402
import look_rule  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

STORE = store_paths.store("meshy")


KEY_FILE = store_paths.user_config("meshy.env")   # the user's, never committed: `export MESHY_API_KEY=msy_...`


def _key_from_env_file(path):
    """MESHY_API_KEY from a shell env file (`export NAME=value` or `NAME=value` lines, quotes allowed), or ''."""
    try:
        with open(path) as handle:
            for line in handle:
                line = line.strip()
                if line.startswith("export "):
                    line = line[len("export "):].strip()
                name, _, value = line.partition("=")
                if name.strip() == "MESHY_API_KEY":
                    return value.strip().strip("'\"")
    except OSError:
        pass
    return ""


def key():
    """The key: MESHY_API_KEY, else ~/.config/indemma/meshy.env (where the user keeps it; sessions that looked only at the two
    others thought there was none, 2026-11-28), else the meshy MCP server's entry in ~/.claude.json. Never printed."""
    if os.environ.get("MESHY_API_KEY", "").startswith("msy_"):
        return os.environ["MESHY_API_KEY"]
    found = _key_from_env_file(KEY_FILE)
    if found.startswith("msy_"):
        return found
    try:
        config = json.load(open(os.path.expanduser("~/.claude.json")))
    except (OSError, ValueError):
        config = {}
    for scope in [config] + list(config.get("projects", {}).values()):
        found = scope.get("mcpServers", {}).get("meshy", {}).get("env", {}).get("MESHY_API_KEY", "")
        if found.startswith("msy_"):
            return found
    sys.exit("meshy.py: no MESHY_API_KEY in the environment, in ~/.config/indemma/meshy.env or in ~/.claude.json's meshy MCP entry")


def call(method, path, body=None):
    look_rule.check_body(body, "meshy.py " + path)
    request = urllib.request.Request(BASE + path, method=method,
                                     data=json.dumps(body).encode() if body is not None else None,
                                     headers={"Authorization": "Bearer " + key(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=120) as reply:
            return json.loads(reply.read())
    except urllib.error.HTTPError as error:
        sys.exit("meshy.py: HTTP %d on %s: %s" % (error.code, path, error.read().decode()[:400]))


def job_dir(job):
    return asset_jobs.job_dir(STORE, job)


def log(job, entry):
    asset_jobs.log(STORE, job, entry)


def last_task(job, step):
    return asset_jobs.last_task(STORE, job, (step,), "SUCCEEDED", "meshy.py", step)


DRY = False   # main() sets it from --dry: run() prints the request and exits before anything is sent


def run(job, step, path, body, shown=None):
    """Sends one task, waits for it, logs it; returns the finished task. Under --dry: prints the request, exits 0."""
    if DRY:
        look_rule.check_body(body, "meshy.py " + path)
        print(json.dumps({"dry": True, "job": job, "step": step, "POST": BASE + path,
                          "body": shown if shown is not None else body}, indent=1, ensure_ascii=False))
        sys.exit(0)
    created = call("POST", path, body)
    task_id = created.get("result", created)
    print("%s %s: task %s sent" % (job, step, task_id), file=sys.stderr)
    while True:
        task = call("GET", "%s/%s" % (path, task_id))
        if task.get("status") in ("SUCCEEDED", "FAILED", "CANCELED", "EXPIRED"):
            break
        print("  %s %s%%" % (task.get("status"), task.get("progress", 0)), file=sys.stderr)
        time.sleep(15)
    log(job, {"step": step, "id": task_id, "status": task.get("status"), "at": time.strftime("%Y-%m-%d %H:%M"),
              "sent": shown if shown is not None else body, "credits": task.get("consumed_credits"),
              "error": task.get("task_error")})
    if task.get("status") != "SUCCEEDED":
        sys.exit("meshy.py: %s %s ended %s: %s" % (job, step, task.get("status"), task.get("task_error")))
    return task


library = asset_jobs.library    # tools/images/img.py: the picture library every picture is filed in


def download(url, out):
    urllib.request.urlretrieve(url, out)
    print("%s (%d bytes)" % (out, os.path.getsize(out)))


def data_uri(file):
    kind = "png" if file.lower().endswith(".png") else "jpeg"
    return "data:image/%s;base64,%s" % (kind, base64.b64encode(open(file, "rb").read()).decode())


def outline(file, bands=12):
    """The shape by height: vertex count, width and the gaps across it in each band, top first. Two columns low down
    are legs; one block from the head to the ground is a bust. Rig and retarget numbers say nothing about this."""
    blob = open(file, "rb").read()
    length = struct.unpack("<I", blob[12:16])[0]
    gltf = json.loads(blob[20:20 + length])
    start = 20 + length + 8
    points = []
    for mesh in gltf["meshes"]:
        for primitive in mesh["primitives"]:
            accessor = gltf["accessors"][primitive["attributes"]["POSITION"]]
            view = gltf["bufferViews"][accessor["bufferView"]]
            at = start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            stride = view.get("byteStride", 12)
            points += [struct.unpack("<3f", blob[at + i * stride:at + i * stride + 12]) for i in range(accessor["count"])]
    low = min(p[1] for p in points)
    high = max(p[1] for p in points)
    print("%s: %d vertices, %.3f high, %.3f wide, %.3f deep" % (os.path.basename(file), len(points), high - low,
          max(p[0] for p in points) - min(p[0] for p in points), max(p[2] for p in points) - min(p[2] for p in points)))
    for band in range(bands - 1, -1, -1):
        bottom = low + (high - low) * band / bands
        xs = sorted(p[0] for p in points if bottom <= p[1] < bottom + (high - low) / bands + 1e-9)
        if not xs:
            continue
        gaps = [(round(a, 2), round(b, 2)) for a, b in zip(xs, xs[1:]) if b - a > 0.04 * (high - low)]
        print("  %3.0f%%: %5d  x %+.2f..%+.2f  gaps %s" % (100 * band / bands, len(xs), xs[0], xs[-1], gaps[:3]))


def parser():
    top = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = top.add_subparsers(dest="command", required=True)
    dry = argparse.ArgumentParser(add_help=False)
    dry.add_argument("--dry", action="store_true", help="print the request and send nothing (no credits)")
    sub.add_parser("balance")
    image = sub.add_parser("image", parents=[dry])
    image.add_argument("job")
    image.add_argument("--prompt", required=True)
    image.add_argument("--pose", default="", choices=["", "t-pose", "a-pose"])
    # nano-banana is Meshy's cheapest picture (3 credits); nano-banana-2 is 6, the others 9. A picture made anywhere
    # else (Midjourney, ChatGPT, Gemini) does as well: save it as JOB/image.png and run image3d --from-image.
    image.add_argument("--model", default="nano-banana")
    image.add_argument("--aspect", default="1:1")
    image.add_argument("--multi", action="store_true", help="several views of the one object (for multi3d)")
    image.add_argument("--image-id", help="the picture's id in the library (default unsorted/JOB)")
    image3d = sub.add_parser("image3d", parents=[dry])
    image3d.add_argument("job")
    image3d.add_argument("--image", help="a local .png or .jpg")
    image3d.add_argument("--image-id", help="a picture of the library (tools/images/img.py list)")
    image3d.add_argument("--from-image", action="store_true", help="the job's own image step")
    image3d.add_argument("--polys", type=int, default=3000)
    image3d.add_argument("--pose", default="", choices=["", "t-pose", "a-pose"])
    image3d.add_argument("--texture-prompt", default="")
    image3d.add_argument("--pbr", action="store_true", help="also a normal, roughness and metal map: relief without more triangles")
    image3d.add_argument("--texture-model", default="", choices=["", "meshy-n1"],
                         help="the paint model, sent as texture_model (meshy-n1: the game's textures); empty = Meshy's default")
    # the house standard (2026-11-28: 179 image3d tasks in the store's job records, every Fornost part, sent meshy-t2.5, smart
    # topology); "latest" (7.1) was the default and a session following the steps switched models without knowing it
    image3d.add_argument("--model", default="meshy-t2.5",
                         help="meshy-t2.5 (the house standard), meshy-t2, meshy-6-lite, meshy-6, meshy-7.1, latest (7.1)")
    text3d = sub.add_parser("text3d", parents=[dry])
    text3d.add_argument("job")
    text3d.add_argument("--body", required=True, help="a request body, as tools/meshy/prompt.py prints one")
    refine = sub.add_parser("refine", parents=[dry])
    refine.add_argument("job")
    refine.add_argument("--texture-prompt", default="")
    rig = sub.add_parser("rig", parents=[dry])
    rig.add_argument("job")
    rig.add_argument("--height", type=float, default=1.8)
    rig.add_argument("--model", help="rig this local .glb (sent as a data URI) instead of the job's own model")
    remesh = sub.add_parser("remesh", parents=[dry])
    remesh.add_argument("job")
    remesh.add_argument("--model", required=True, help="a local .glb (sent as a data URI), e.g. a community download")
    remesh.add_argument("--decimate", type=int, choices=[1, 2, 3, 4],
                        help="Meshy's adaptive decimation (1 ultra .. 4 low): keeps the surface and its UVs")
    remesh.add_argument("--polys", type=int, default=6000, help="a new closed surface at about this many triangles")
    retexture = sub.add_parser("retexture", parents=[dry], help="paint the job's own image3d mesh again, kept as retexture-MODEL.glb")
    retexture.add_argument("job")
    retexture.add_argument("--image-id", help="the style picture from the library (tools/images/img.py list)")
    retexture.add_argument("--from-image", action="store_true", help="the job's own image step")
    retexture.add_argument("--texture-prompt", default="", help="words instead of a picture (not with meshy-n1)")
    retexture.add_argument("--mesh", help="send this GLB instead of the job's image3d task (a task Meshy no longer finds, e.g. made on another machine)")
    retexture.add_argument("--model", default="meshy-n1",
                           help="meshy-n1 (a clean 2K base colour from the picture alone), meshy-7, meshy-6, meshy-6-lite")
    multi3d = sub.add_parser("multi3d", parents=[dry])
    multi3d.add_argument("job")
    multi3d.add_argument("--polys", type=int, default=3000)
    multi3d.add_argument("--model", default="latest")
    shape = sub.add_parser("outline")
    shape.add_argument("file")
    return top


def main():
    global DRY
    args = parser().parse_args()
    DRY = bool(getattr(args, "dry", False))

    if args.command == "balance":
        print(json.dumps(call("GET", "/v1/balance")))
    elif args.command == "outline":
        outline(args.file)
    elif args.command == "image":
        body = {"ai_model": args.model, "prompt": args.prompt, "aspect_ratio": args.aspect, "remove_background": True}
        if args.pose:
            body["pose_mode"] = args.pose
        if args.multi:
            body["generate_multi_view"] = True
            body.pop("aspect_ratio", None)
        task = run(args.job, "image", "/v1/text-to-image", body)
        settings = {k: v for k, v in body.items() if k in ("aspect_ratio", "pose_mode", "generate_multi_view")}
        first = None
        for n, url in enumerate(task["image_urls"]):
            out = os.path.join(job_dir(args.job), "image.png" if n == 0 else "view%d.png" % n)
            download(url, out)
            filed = library().add((args.image_id or "unsorted/" + args.job) if n == 0 else first + "-view%d" % n, out,
                                  provider="meshy", model=args.model, how="text" if n == 0 else "multi-view",
                                  prompt=args.prompt, settings=settings, task=task.get("id"),
                                  credits=task.get("consumed_credits") if n == 0 else 0,
                                  **{"from": [first] if n else []})
            first = first or filed["id"]
        library().index(quiet=True)
    elif args.command == "image3d":
        file = os.path.join(job_dir(args.job), "image.png") if args.from_image else args.image
        if args.image_id:
            file = library().picture(args.image_id)
        if not file or not os.path.exists(file):
            sys.exit("meshy.py: image3d wants --image FILE, --image-id ID or --from-image after an image step")
        body = {"image_url": data_uri(file), "ai_model": args.model, "topology": "triangle",
                "target_polycount": args.polys, "should_remesh": True, "should_texture": True, "enable_pbr": args.pbr,
                "target_formats": ["glb"]}
        if args.pose:
            body["pose_mode"] = args.pose
        if args.texture_prompt:
            body["texture_prompt"] = args.texture_prompt
        if args.texture_model:
            body["texture_model"] = args.texture_model
        if args.model.startswith("meshy-t2"):
            # T2 and T2.5 (Meshy's game models) want their smart topology, not a remesh.
            body["model_type"] = "smart-topology"
            body.pop("should_remesh", None)
        shown = dict(body, image_url=os.path.abspath(file))
        task = run(args.job, "image3d", "/v1/image-to-3d", body, shown)
        out = os.path.join(job_dir(args.job), "model.glb")
        download(task["model_urls"]["glb"], out)
        library().used(file, {"tool": "meshy", "job": args.job, "step": "image3d", "model": args.model,
                              "task": task.get("id"), "credits": task.get("consumed_credits")}, args.image_id)
        outline(out)
    elif args.command == "multi3d":
        folder = job_dir(args.job)
        files = [os.path.join(folder, "image.png")] + sorted(os.path.join(folder, f) for f in os.listdir(folder)
                                                              if f.startswith("view") and f.endswith(".png"))
        files = [f for f in files if os.path.exists(f)][:4]
        body = {"image_urls": [data_uri(f) for f in files], "ai_model": args.model, "topology": "triangle",
                "target_polycount": args.polys, "should_remesh": True, "should_texture": True, "enable_pbr": False,
                "target_formats": ["glb"]}
        shown = dict(body, image_urls=files)
        task = run(args.job, "multi3d", "/v1/multi-image-to-3d", body, shown)
        out = os.path.join(folder, "model.glb")
        download(task["model_urls"]["glb"], out)
        for f in files:
            library().used(f, {"tool": "meshy", "job": args.job, "step": "multi3d", "model": args.model,
                               "task": task.get("id"), "credits": task.get("consumed_credits") if f == files[0] else 0})
        outline(out)
    elif args.command == "text3d":
        body = json.load(open(args.body))
        body.pop("_indemma", None)
        task = run(args.job, "text3d", "/v2/text-to-3d", body)
        download(task["model_urls"]["glb"], os.path.join(job_dir(args.job), "preview.glb"))
    elif args.command == "refine":
        body = {"mode": "refine", "preview_task_id": last_task(args.job, "text3d")["id"], "enable_pbr": False,
                "texture_resolution": "2k", "target_formats": ["glb"]}
        if args.texture_prompt:
            body["texture_prompt"] = args.texture_prompt
        task = run(args.job, "refine", "/v2/text-to-3d", body)
        out = os.path.join(job_dir(args.job), "model.glb")
        download(task["model_urls"]["glb"], out)
        outline(out)
    elif args.command == "retexture":
        # The same mesh, painted again: Meshy N1 (2026-11) takes a picture only, gives one 2K base colour map, no PBR.
        body = {"ai_model": args.model, "enable_pbr": False, "texture_resolution": "2k", "target_formats": ["glb"]}
        if args.mesh:
            body["model_url"] = "data:model/gltf-binary;base64," + base64.b64encode(open(args.mesh, "rb").read()).decode()
        else:
            body["input_task_id"] = last_task(args.job, "image3d")["id"]
        file = os.path.join(job_dir(args.job), "image.png") if args.from_image else None
        if args.image_id:
            file = library().picture(args.image_id)
        if file:
            body["image_style_url"] = data_uri(file)
        elif args.texture_prompt and args.model != "meshy-n1":
            body["text_style_prompt"] = args.texture_prompt
        else:
            sys.exit("meshy.py: retexture wants --image-id or --from-image (or --texture-prompt, not with meshy-n1)")
        shown = dict(body, image_style_url=os.path.abspath(file)) if file else dict(body)
        if args.mesh:
            shown["model_url"] = os.path.abspath(args.mesh)
        task = run(args.job, "retexture", "/v1/retexture", body, shown)
        out = os.path.join(job_dir(args.job), "retexture-%s.glb" % args.model)
        download(task["model_urls"]["glb"], out)
        if file:
            library().used(file, {"tool": "meshy", "job": args.job, "step": "retexture", "model": args.model,
                                  "task": task.get("id"), "credits": task.get("consumed_credits")}, args.image_id)
        outline(out)
    elif args.command == "remesh":
        body = {"model_url": "data:application/octet-stream;base64," + base64.b64encode(open(args.model, "rb").read()).decode(),
                "target_formats": ["glb"], "topology": "triangle"}
        if args.decimate:
            body["decimation_mode"] = args.decimate
        else:
            body["target_polycount"] = args.polys
        task = run(args.job, "remesh", "/v1/remesh", body, dict(body, model_url=os.path.abspath(args.model)))
        out = os.path.join(job_dir(args.job), "model.glb")
        download(task["model_urls"]["glb"], out)
        outline(out)
    elif args.command == "rig" and args.model:
        body = {"model_url": "data:model/gltf-binary;base64," + base64.b64encode(open(args.model, "rb").read()).decode(),
                "height_meters": args.height}
        task = run(args.job, "rig", "/v1/rigging", body, {"model_url": os.path.abspath(args.model), "height_meters": args.height})
        download(task.get("result", {})["rigged_character_glb_url"], os.path.join(job_dir(args.job), "rigged.glb"))
    elif args.command == "rig":
        made = None
        for step in ("remesh", "image3d", "refine"):
            try:
                made = last_task(args.job, step)
                break
            except SystemExit:
                continue
        if made is None:
            sys.exit("meshy.py: job %s has no model to rig" % args.job)
        task = run(args.job, "rig", "/v1/rigging", {"input_task_id": made["id"], "height_meters": args.height})
        result = task.get("result", {})
        download(result["rigged_character_glb_url"], os.path.join(job_dir(args.job), "rigged.glb"))


if __name__ == "__main__":
    main()
