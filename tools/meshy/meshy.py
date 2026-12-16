#!/usr/bin/env python3
"""Meshy's REST API for Indemma models: each step sends one task, waits, downloads, and keeps a record.

The how-to is docs/current/assets-and-models.md, "Meshy"; read it before spending credits.

    tools/meshy/meshy.py balance
    tools/meshy/meshy.py image   JOB --prompt "..." [--pose t-pose] [--model nano-banana]        3 credits
    tools/meshy/meshy.py image3d JOB (--image FILE | --from-image) [--polys 3000] [--pose a-pose] [--texture-model meshy-n1]
                                 15 with meshy-t2.5 or meshy-6-lite, 30 with meshy-7.1/latest/meshy-6
    tools/meshy/meshy.py image   JOB --multi --prompt "..."   several views of one object, then:
    tools/meshy/meshy.py multi3d JOB [--polys 3000]           3D from the job's image.png and view*.png (1-4)  30
    tools/meshy/meshy.py text3d  JOB --body request.json   (tools/meshy/prompt.py makes one; mesh and paint in one task)  15-30
    tools/meshy/meshy.py retexture JOB (--image-id ID | --from-image) [--model meshy-n1]  the job's mesh, new paint  10
    tools/meshy/meshy.py remesh  JOB --model FILE.glb (--decimate 4 | --polys 6000)   a download, before rig   5
    tools/meshy/meshy.py rig     JOB [--height 1.83] [--quadruped]       bipeds, or four-legged beasts  5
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

Meshy's API v2 (2026-12-02; v1 stops 2027-03-15): every task is created by POST on its endpoint and read back from
/tasks/ID; its results sit under "output". send() is the one place that does it (img.py's pictures too), and call()
refuses a field v2 no longer takes (GONE) before anything is sent.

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

BASE = "https://api.meshy.ai/openapi/v2"
FINAL = ("SUCCEEDED", "FAILED", "CANCELED")
# v1 fields that v2 answers with 400 parameter_unknown (docs.meshy.ai/en/api/migrate-to-v2/reference, 2026-12-03),
# with what replaces them; an old body file or a v1 habit stops here, before a request leaves the machine.
GONE = {"mode": "one call: should_texture and texture_model (tools/meshy/prompt.py makes the body)",
        "preview_task_id": "one text3d call", "model_type": "ai_model alone (meshy-t2.5 is smart topology)",
        "remove_background": "background ('opaque' keeps it; transparent is the default)",
        "image_style_url": "texture_image_url", "text_style_prompt": "texture_prompt",
        "hd_texture": "texture_resolution '4k'", "ultra_mode": "geometry_resolution '2k'",
        "is_a_t_pose": "pose_mode 't-pose'", "enable_original_uv": "uv_mode", "art_style": "nothing",
        "negative_prompt": "nothing", "symmetry_mode": "nothing", "surface_mode": "nothing",
        "alpha_thumbnail": "nothing", "texture_richness": "nothing", "name": "nothing"}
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


def check_v2(body, where):
    """Stops on a field Meshy's API v2 refuses (GONE), saying what replaces it."""
    stale = sorted(set(body or {}) & set(GONE))
    if stale:
        sys.exit("%s: Meshy API v2 refuses %s; use %s" % (where, ", ".join(stale), "; ".join(
            "%s -> %s" % (name, GONE[name]) for name in stale)))


def call(method, path, body=None):
    look_rule.check_body(body, "meshy.py " + path)
    check_v2(body, "meshy.py " + path)
    request = urllib.request.Request(BASE + path, method=method,
                                     data=json.dumps(body).encode() if body is not None else None,
                                     headers={"Authorization": "Bearer " + key(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=120) as reply:
            return json.loads(reply.read())
    except urllib.error.HTTPError as error:
        sys.exit("meshy.py: HTTP %d on %s: %s" % (error.code, path, error.read().decode()[:400]))


def send(path, body, who="meshy.py", every=10):
    """Creates one task (POST path) and waits for it on /tasks/ID; returns the finished task object (any FINAL status)."""
    task_id = call("POST", path, body)["id"]
    print("%s: task %s sent" % (who, task_id), file=sys.stderr)
    while True:
        task = call("GET", "/tasks/" + task_id)
        if task.get("status") in FINAL:
            return task
        print("  %s %s%%" % (task.get("status"), task.get("progress") or 0), file=sys.stderr)
        time.sleep(every)


def output(task, field):
    """One result of a finished task (v2 keeps them under "output"; a missing one is null)."""
    return (task.get("output") or {}).get(field)


def glb_url(task):
    return (output(task, "model_urls") or {})["glb"]


def glb_uri(file):
    return "data:model/gltf-binary;base64," + base64.b64encode(open(file, "rb").read()).decode()


TEXTURE_MODELS = ("meshy-n1", "meshy-7", "meshy-6-lite")


def texture_model(chosen, ai_model, prompt="", pbr=False, multi=False):
    """The paint model v2 wants on every textured task. Unchosen: what v1 used for that ai_model (meshy-7, or
    meshy-6-lite for meshy-6-lite's image-to-3D), the migration guide's own map. meshy-n1 paints from the picture only."""
    chosen = chosen or ("meshy-6-lite" if ai_model == "meshy-6-lite" and not multi else "meshy-7")
    if chosen == "meshy-n1" and (prompt or pbr):
        sys.exit("meshy.py: meshy-n1 paints from the picture alone: no --texture-prompt, no --pbr "
                 "(give --texture-model meshy-7 for those)")
    return chosen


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
        check_v2(body, "meshy.py " + path)
        print(json.dumps({"dry": True, "job": job, "step": step, "POST": BASE + path,
                          "body": shown if shown is not None else body}, indent=1, ensure_ascii=False))
        sys.exit(0)
    task = send(path, body, "%s %s" % (job, step), every=15)
    log(job, {"step": step, "id": task["id"], "status": task.get("status"), "at": time.strftime("%Y-%m-%d %H:%M"),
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
    image3d.add_argument("--pbr", action="store_true", help="also a normal, roughness and metal map: relief without more triangles (not with meshy-n1)")
    image3d.add_argument("--texture-model", default="", choices=("",) + TEXTURE_MODELS,
                         help="the paint model (meshy-n1: the game's textures, from the picture alone); empty = what v1 "
                              "used for this --model (meshy-7, or meshy-6-lite)")
    # the house standard (2026-11-28: 179 image3d tasks in the store's job records, every Fornost part, sent meshy-t2.5, smart
    # topology); "latest" (7.1) was the default and a session following the steps switched models without knowing it
    image3d.add_argument("--model", default="meshy-t2.5",
                         help="meshy-t2.5 (the house standard), meshy-t2, meshy-6-lite, meshy-6, meshy-7.1, latest (7.1)")
    text3d = sub.add_parser("text3d", parents=[dry])
    text3d.add_argument("job")
    text3d.add_argument("--body", required=True, help="a request body, as tools/meshy/prompt.py prints one (model.text3d_body)")
    rig = sub.add_parser("rig", parents=[dry])
    rig.add_argument("job")
    rig.add_argument("--height", type=float, default=1.8)
    rig.add_argument("--quadruped", action="store_true", help="a four-legged beast (Meshy's quadruped rig; same price)")
    # v2's default skeleton is mixamo; meshyrig is what v1 made (v2's has 28 bones in metres, v1's 24 in centimetres).
    rig.add_argument("--skeleton", default="meshyrig", help="skeleton_template for a biped: meshyrig, mixamo, ue5_mannequin, ...")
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
    retexture.add_argument("--model", default="meshy-n1", choices=TEXTURE_MODELS,
                           help="sent as texture_model: meshy-n1 (a clean 2K base colour from the picture alone), meshy-7, meshy-6-lite")
    multi3d = sub.add_parser("multi3d", parents=[dry])
    multi3d.add_argument("job")
    multi3d.add_argument("--polys", type=int, default=3000)
    multi3d.add_argument("--model", default="latest", help="latest (7.1), meshy-7.1, meshy-6, meshy-6-lite (no T2 here)")
    multi3d.add_argument("--texture-model", default="", choices=("",) + TEXTURE_MODELS)
    shape = sub.add_parser("outline")
    shape.add_argument("file")
    return top


def main():
    global DRY
    args = parser().parse_args()
    DRY = bool(getattr(args, "dry", False))

    if args.command == "balance":
        print(json.dumps(call("GET", "/balance")))
    elif args.command == "outline":
        outline(args.file)
    elif args.command == "image":
        body = {"ai_model": args.model, "prompt": args.prompt, "aspect_ratio": args.aspect}   # v2: transparent by default
        if args.pose:
            body["pose_mode"] = args.pose
        if args.multi:
            body["generate_multi_view"] = True
            body.pop("aspect_ratio", None)
        task = run(args.job, "image", "/text-to-image", body)
        settings = {k: v for k, v in body.items() if k in ("aspect_ratio", "pose_mode", "generate_multi_view")}
        first = None
        for n, url in enumerate(output(task, "image_urls") or []):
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
                "target_polycount": args.polys, "should_texture": True, "enable_pbr": args.pbr, "target_formats": ["glb"],
                "texture_model": texture_model(args.texture_model, args.model, args.texture_prompt, args.pbr)}
        if not args.model.startswith("meshy-t2"):
            body["should_remesh"] = True   # T2 and T2.5 (the game models) make their own smart topology, no remesh
        if args.pose:
            body["pose_mode"] = args.pose
        if args.texture_prompt:
            body["texture_prompt"] = args.texture_prompt
        shown = dict(body, image_url=os.path.abspath(file))
        task = run(args.job, "image3d", "/image-to-3d", body, shown)
        out = os.path.join(job_dir(args.job), "model.glb")
        download(glb_url(task), out)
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
                "target_formats": ["glb"], "texture_model": texture_model(args.texture_model, args.model, multi=True)}
        shown = dict(body, image_urls=files)
        task = run(args.job, "multi3d", "/multi-image-to-3d", body, shown)
        out = os.path.join(folder, "model.glb")
        download(glb_url(task), out)
        for f in files:
            library().used(f, {"tool": "meshy", "job": args.job, "step": "multi3d", "model": args.model,
                               "task": task.get("id"), "credits": task.get("consumed_credits") if f == files[0] else 0})
        outline(out)
    elif args.command == "text3d":
        body = json.load(open(args.body))
        body.pop("_indemma", None)
        # One call makes the mesh and paints it (v2; the preview and refine steps stop 2027-03-15).
        task = run(args.job, "text3d", "/text-to-3d", body)
        out = os.path.join(job_dir(args.job), "model.glb")
        download(glb_url(task), out)
        outline(out)
    elif args.command == "retexture":
        # The same mesh, painted again: Meshy N1 (2026-11) takes a picture only, gives one 2K base colour map, no PBR.
        body = {"texture_model": args.model, "enable_pbr": False, "texture_resolution": "2k", "target_formats": ["glb"]}
        if args.mesh:
            body["model_url"] = glb_uri(args.mesh)
        else:
            body["input_task_id"] = last_task(args.job, "image3d")["id"]
        file = os.path.join(job_dir(args.job), "image.png") if args.from_image else None
        if args.image_id:
            file = library().picture(args.image_id)
        if file:
            body["texture_image_url"] = data_uri(file)
        elif args.texture_prompt and args.model != "meshy-n1":
            body["texture_prompt"] = args.texture_prompt
        else:
            sys.exit("meshy.py: retexture wants --image-id or --from-image (or --texture-prompt, not with meshy-n1)")
        shown = dict(body, texture_image_url=os.path.abspath(file)) if file else dict(body)
        if args.mesh:
            shown["model_url"] = os.path.abspath(args.mesh)
        task = run(args.job, "retexture", "/retexture", body, shown)
        out = os.path.join(job_dir(args.job), "retexture-%s.glb" % args.model)
        download(glb_url(task), out)
        if file:
            library().used(file, {"tool": "meshy", "job": args.job, "step": "retexture", "model": args.model,
                                  "task": task.get("id"), "credits": task.get("consumed_credits")}, args.image_id)
        outline(out)
    elif args.command == "remesh":
        body = {"model_url": glb_uri(args.model), "target_formats": ["glb"], "topology": "triangle"}
        if args.decimate:
            body["decimation_mode"] = args.decimate
        else:
            body["target_polycount"] = args.polys
        task = run(args.job, "remesh", "/remesh", body, dict(body, model_url=os.path.abspath(args.model)))
        out = os.path.join(job_dir(args.job), "model.glb")
        download(glb_url(task), out)
        outline(out)
    elif args.command == "rig":
        body = {"height_meters": args.height}
        if args.quadruped:
            body["animation_type"] = "quadruped"   # skeleton_template is for bipeds only (400 with a quadruped)
        else:
            body["skeleton_template"] = args.skeleton
        if args.model:
            body["model_url"] = glb_uri(args.model)
            shown = dict(body, model_url=os.path.abspath(args.model))
        else:
            body["input_task_id"] = rig_source(args.job)["id"]
            shown = body
        task = run(args.job, "rig", "/rigging", body, shown)
        download(output(task, "rigged_character_glb_url"), os.path.join(job_dir(args.job), "rigged.glb"))


def rig_source(job):
    """The job's newest model to rig: a remesh, else image3d, else its painted text3d (refine, before API v2)."""
    for step in ("remesh", "image3d", "refine", "text3d"):
        try:
            return last_task(job, step)
        except SystemExit:
            continue
    sys.exit("meshy.py: job %s has no model to rig" % job)


if __name__ == "__main__":
    main()
