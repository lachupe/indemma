import hashlib
import io
import json
import os
import math
import sys
import zlib

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared.gzip_io import gzip_writer  # noqa: E402


def digest(value):
    data = value if isinstance(value, bytes) else np.ascontiguousarray(value).tobytes()
    return hashlib.sha256(data).hexdigest()[:16]


def conjugate_gradient(diagonal, right):
    x, r = np.zeros(len(right)), right.copy()
    p, rr = r.copy(), r @ r
    for _ in range(3000):
        if np.linalg.norm(r) <= 1e-9 * np.linalg.norm(right):
            break
        q = diagonal * p
        q[1:] -= p[:-1]
        q[:-1] -= p[1:]
        step = rr / (p @ q)
        x += step * p
        r -= step * q
        after = r @ r
        p = r + after / rr * p
        rr = after
    return x


def linear_algebra(a, b, m):
    a32, b32 = a.astype(np.float32), b.astype(np.float32)
    yield "blas.dot_f64", np.array([a[k:] @ b[k:] for k in range(64)])
    yield "blas.dot_f32", np.array([a32[k:] @ b32[k:] for k in range(64)])
    yield "blas.norm", np.array([np.linalg.norm(a[k:]) for k in range(64)])
    yield "blas.matvec", m @ a[:180]
    yield "blas.matmul", m @ m.T
    yield "blas.matmul_3x3", np.matmul(a[:90000].reshape(-1, 3, 3), b[:90000].reshape(-1, 3, 3))
    yield "blas.conjugate_gradient", conjugate_gradient(b[:6000] + 2.0, a[:6000])
    yield "lapack.solve", np.linalg.solve(m, a[:180])
    yield "lapack.inv", np.linalg.inv(m)
    yield "lapack.cholesky", np.linalg.cholesky(m @ m.T)
    yield "lapack.svd", np.linalg.svd(m[:40, :3])[2]
    yield "lapack.lstsq", np.linalg.lstsq(m[:, :40], a[:180], rcond=None)[0]


def numpy_functions(a, b):
    yield "numpy.sum_f64", np.array([a[k:].sum() for k in range(64)])
    yield "numpy.sum_f32", np.array([a.astype(np.float32)[k:].sum() for k in range(64)])
    yield "numpy.mean", a[:180_000].reshape(300, 600).mean(axis=0)
    yield "numpy.einsum", np.einsum("i,i->", a, b)
    yield "numpy.argsort", np.argsort(np.round(a[:50_000]).astype(np.float32)).astype(np.int64)
    for kind in (np.float64, np.float32):
        x, y = a.astype(kind), b.astype(kind)
        for name in ("sin", "cos", "tan", "arctan", "cbrt"):
            yield "numpy.%s_%s" % (name, kind.__name__), getattr(np, name)(x)
        for name in ("exp", "expm1", "tanh"):
            yield "numpy.%s_%s" % (name, kind.__name__), getattr(np, name)(x / 100)
        for name in ("log", "log2", "sqrt"):
            yield "numpy.%s_%s" % (name, kind.__name__), getattr(np, name)(y)
        yield "numpy.power_%s" % kind.__name__, np.power(y, kind(2.2))
        yield "numpy.arctan2_%s" % kind.__name__, np.arctan2(x, y)
        yield "numpy.hypot_%s" % kind.__name__, np.hypot(x, y)


def math_library(a, b):
    for name in ("sin", "cos", "tan", "atan", "sinh", "tanh", "cbrt", "erf", "exp"):
        call = getattr(math, name)
        yield "libm.%s" % name, np.array([call(v / 100) for v in a])
    yield "libm.log", np.array([math.log(v) for v in b])
    yield "libm.pow", np.array([math.pow(v, 2.2) for v in b])
    yield "libm.atan2", np.array([math.atan2(x, y) for x, y in zip(a, b, strict=True)])
    yield "libm.hypot", np.array([math.hypot(x, y) for x, y in zip(a, b, strict=True)])


def packing(raw):
    for level in (1, 6, 9):
        yield "zlib.level_%d" % level, zlib.compress(raw, level)
    buffer = io.BytesIO()
    with gzip_writer(buffer) as writer:
        writer.write(raw)
    yield "gzip.mtime_0", buffer.getvalue()


def pictures(a):
    waves = np.add.outer(np.arange(240) * 3, np.arange(320) * 2)[:, :, None] * np.array([1, 2, 3])
    pixels = ((waves + a[: 240 * 320 * 3 // 2].repeat(2).reshape(240, 320, 3) / 40) % 256).astype(np.uint8)
    picture = Image.fromarray(pixels)
    grey = picture.convert("F")
    for name in ("BILINEAR", "BOX", "BICUBIC", "LANCZOS"):
        kind = getattr(Image, name)
        yield "pillow.resize_%s" % name.lower(), picture.resize((131, 97), kind).tobytes()
        yield "pillow.resize_f_%s" % name.lower(), grey.resize((131, 97), kind).tobytes()
    yield "pillow.min_filter", picture.filter(ImageFilter.MinFilter(5)).tobytes()
    ways = {
        "png": ("PNG", {}),
        "webp_lossless": ("WEBP", {"lossless": True, "exact": True, "quality": 100, "method": 4}),
        "webp_lossy": ("WEBP", {"quality": 85, "method": 4}),
        "jpeg": ("JPEG", {"quality": 90}),
    }
    for name, (form, options) in ways.items():
        packed = io.BytesIO()
        picture.save(packed, form, **options)
        yield "pillow.%s_bytes" % name, packed.getvalue()
        yield "pillow.%s_pixels" % name, Image.open(io.BytesIO(packed.getvalue())).convert("RGB").tobytes()


def fingerprint():
    numbers = np.random.Generator(np.random.PCG64(1230))
    a = numbers.random(200_003) * 2000.0 - 1000.0
    b = numbers.random(200_003) * 3.0 + 0.001
    m = numbers.random((180, 180)) + np.eye(180) * 20
    few_a, few_b = a[:40_000].tolist(), b[:40_000].tolist()
    raw = np.round(a[:120_000], 2).tobytes() + json.dumps([round(v, 3) for v in few_a]).encode()
    parts = (linear_algebra(a, b, m), numpy_functions(a, b), math_library(few_a, few_b), packing(raw), pictures(a))
    return {name: digest(value) for part in parts for name, value in part}


if __name__ == "__main__":
    print(json.dumps(fingerprint(), indent=1))
