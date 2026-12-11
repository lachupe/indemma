import gzip
from contextlib import contextmanager, nullcontext
from io import BufferedWriter, TextIOWrapper
from os import PathLike
from typing import BinaryIO, Iterator, Literal, TextIO


@contextmanager
def gzip_writer(
    target: str | bytes | PathLike | BinaryIO,
    mode: Literal["wb", "wt"] = "wb",
    *,
    compresslevel: int = 9,
    mtime: int = 0,
) -> Iterator[BinaryIO | TextIO]:
    with (open(target, "wb") if isinstance(target, (str, bytes, PathLike)) else nullcontext(target)) as raw:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw, compresslevel=compresslevel, mtime=mtime) as packed:
            if mode == "wt":
                with TextIOWrapper(BufferedWriter(packed), encoding="utf-8", newline="\n") as wrapper:
                    yield wrapper
            else:
                yield packed
