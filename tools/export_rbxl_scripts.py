#!/usr/bin/env python3
"""Extract Script sources from a Roblox binary place without executing them.

The parser intentionally reads only the binary chunks needed for a source export:
INST (classes and referents), PROP (Name and Source) and PRNT (hierarchy).
The file format is documented by the open-source rbx-dom project:
https://dom.rojo.space/binary.html
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import struct
import sys
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

VENDOR_DIR = Path(__file__).with_name("_vendor")
if VENDOR_DIR.exists():
    sys.path.insert(0, str(VENDOR_DIR))

try:
    from compression import zstd as stdlib_zstd
except ImportError:  # Python 3.13 and earlier
    stdlib_zstd = None

try:
    import zstandard as external_zstd
except ImportError:
    external_zstd = None

try:
    import lz4.block as lz4_block
except ImportError:
    lz4_block = None


SCRIPT_CLASSES = {"Script", "LocalScript", "ModuleScript"}
SCRIPT_SUFFIX = {
    "Script": ".server.luau",
    "LocalScript": ".client.luau",
    "ModuleScript": ".module.luau",
}
WINDOWS_RESERVED = {
    "CON", "PRN", "AUX", "NUL",
    *(f"COM{i}" for i in range(1, 10)),
    *(f"LPT{i}" for i in range(1, 10)),
}


class FormatError(RuntimeError):
    pass


@dataclass
class InstanceRecord:
    referent: int
    class_name: str
    name: str = ""
    source: bytes | None = None
    parent: int = -1
    properties: dict[str, object] = field(default_factory=dict)


class Reader:
    def __init__(self, data: bytes):
        self.data = data
        self.offset = 0

    def read(self, count: int) -> bytes:
        end = self.offset + count
        if end > len(self.data):
            raise FormatError(
                f"Unexpected end of data at {self.offset}; wanted {count} bytes"
            )
        result = self.data[self.offset:end]
        self.offset = end
        return result

    def u8(self) -> int:
        return self.read(1)[0]

    def u16(self) -> int:
        return struct.unpack("<H", self.read(2))[0]

    def u32(self) -> int:
        return struct.unpack("<I", self.read(4))[0]

    def i32(self) -> int:
        return struct.unpack("<i", self.read(4))[0]

    def string_bytes(self) -> bytes:
        return self.read(self.u32())

    def string(self) -> str:
        return self.string_bytes().decode("utf-8", errors="replace")


def decode_interleaved_i32(reader: Reader, count: int, *, cumulative: bool) -> list[int]:
    raw = reader.read(count * 4)
    decoded: list[int] = []
    running = 0
    for index in range(count):
        encoded = int.from_bytes(
            bytes(raw[index + lane * count] for lane in range(4)),
            byteorder="big",
            signed=False,
        )
        value = (encoded >> 1) ^ -(encoded & 1)
        if cumulative:
            running += value
            value = running
        decoded.append(value)
    return decoded


def decompress_chunk(body: bytes, compressed_len: int, uncompressed_len: int) -> bytes:
    if compressed_len == 0:
        if len(body) != uncompressed_len:
            raise FormatError("Uncompressed chunk length mismatch")
        return body
    if body.startswith(b"\x28\xb5\x2f\xfd"):
        if stdlib_zstd is not None:
            data = stdlib_zstd.decompress(body)
        elif external_zstd is not None:
            data = external_zstd.ZstdDecompressor().decompress(
                body, max_output_size=uncompressed_len
            )
        else:
            raise RuntimeError(
                "Zstandard support is unavailable. Install tools/requirements-export.txt."
            )
    else:
        if lz4_block is None:
            raise RuntimeError(
                "LZ4 support is unavailable. Install tools/requirements-export.txt."
            )
        data = lz4_block.decompress(body, uncompressed_size=uncompressed_len)
    if len(data) != uncompressed_len:
        raise FormatError(
            f"Chunk expanded to {len(data)} bytes, expected {uncompressed_len}"
        )
    return data


def iter_chunks(place: Path):
    with place.open("rb") as handle:
        header = handle.read(32)
        if len(header) != 32 or not header.startswith(b"<roblox!\x89\xff\r\n\x1a\n"):
            raise FormatError(f"{place} is not a Roblox binary place")
        while True:
            chunk_header = handle.read(16)
            if not chunk_header:
                break
            if len(chunk_header) != 16:
                raise FormatError("Truncated chunk header")
            chunk_name = chunk_header[:4].rstrip(b"\x00").decode("ascii", errors="replace")
            compressed_len, uncompressed_len, reserved = struct.unpack(
                "<III", chunk_header[4:]
            )
            if reserved != 0:
                raise FormatError(f"Unexpected reserved value in {chunk_name}")
            stored_len = compressed_len or uncompressed_len
            body = handle.read(stored_len)
            if len(body) != stored_len:
                raise FormatError(f"Truncated {chunk_name} chunk")
            yield chunk_name, decompress_chunk(body, compressed_len, uncompressed_len)
            if chunk_name == "END":
                break


def parse_place(place: Path) -> tuple[dict[int, InstanceRecord], dict[str, int]]:
    classes: dict[int, tuple[str, list[int]]] = {}
    instances: dict[int, InstanceRecord] = {}
    pending_props: list[bytes] = []
    parent_chunk: bytes | None = None
    chunk_counts: Counter[str] = Counter()

    for chunk_name, data in iter_chunks(place):
        chunk_counts[chunk_name] += 1
        reader = Reader(data)
        if chunk_name == "INST":
            class_id = reader.u32()
            class_name = reader.string()
            object_format = reader.u8()
            count = reader.u32()
            referents = decode_interleaved_i32(reader, count, cumulative=True)
            if object_format == 1:
                reader.read(count)
            elif object_format != 0:
                raise FormatError(f"Unknown object format {object_format}")
            classes[class_id] = (class_name, referents)
            for referent in referents:
                instances[referent] = InstanceRecord(referent, class_name)
        elif chunk_name == "PROP":
            pending_props.append(data)
        elif chunk_name == "PRNT":
            parent_chunk = data

    for data in pending_props:
        reader = Reader(data)
        class_id = reader.u32()
        property_name = reader.string()
        type_id = reader.u8()
        class_info = classes.get(class_id)
        if class_info is None:
            raise FormatError(f"PROP references missing class id {class_id}")
        _class_name, referents = class_info
        if property_name not in {"Name", "Source"}:
            continue
        if type_id not in {0x01, 0x1D}:
            raise FormatError(
                f"Unexpected type 0x{type_id:02x} for {property_name}"
            )
        values = [reader.string_bytes() for _ in referents]
        for referent, value in zip(referents, values, strict=True):
            record = instances[referent]
            if property_name == "Name":
                record.name = value.decode("utf-8", errors="replace")
            else:
                record.source = value

    if parent_chunk is None:
        raise FormatError("Place has no PRNT hierarchy chunk")
    reader = Reader(parent_chunk)
    version = reader.u8()
    if version != 0:
        raise FormatError(f"Unsupported PRNT version {version}")
    count = reader.u32()
    children = decode_interleaved_i32(reader, count, cumulative=True)
    parents = decode_interleaved_i32(reader, count, cumulative=True)
    for child, parent in zip(children, parents, strict=True):
        if child in instances:
            instances[child].parent = parent

    return instances, dict(sorted(chunk_counts.items()))


def safe_component(value: str, fallback: str) -> str:
    value = re.sub(r"[<>:\"/\\|?*\x00-\x1f]", "_", value).strip(" .")
    value = re.sub(r"\s+", " ", value)
    if not value:
        value = fallback
    if value.upper() in WINDOWS_RESERVED:
        value = f"_{value}"
    return value[:64]


def original_path(record: InstanceRecord, instances: dict[int, InstanceRecord]) -> str:
    parts: list[str] = []
    seen: set[int] = set()
    current: InstanceRecord | None = record
    while current is not None and current.referent not in seen:
        seen.add(current.referent)
        parts.append(current.name or current.class_name)
        current = instances.get(current.parent)
    return "/".join(reversed(parts))


def output_path(record: InstanceRecord, instances: dict[int, InstanceRecord], root: Path) -> Path:
    ancestors: list[InstanceRecord] = []
    seen: set[int] = {record.referent}
    parent = instances.get(record.parent)
    while parent is not None and parent.referent not in seen:
        seen.add(parent.referent)
        ancestors.append(parent)
        parent = instances.get(parent.parent)
    if ancestors:
        top = ancestors[-1]
        top_component = safe_component(top.name or top.class_name, top.class_name)
        directory = root / f"{top_component}__{top.referent}" / record.class_name
    else:
        directory = root / "DataModel" / record.class_name
    filename = safe_component(record.name or record.class_name, record.class_name)
    return directory / f"{filename}__{record.referent}{SCRIPT_SUFFIX[record.class_name]}"


def export_scripts(place: Path, output: Path, manifest_path: Path) -> dict[str, object]:
    instances, chunk_counts = parse_place(place)
    scripts = [
        record
        for record in instances.values()
        if record.class_name in SCRIPT_CLASSES and record.source is not None
    ]
    scripts.sort(key=lambda item: (original_path(item, instances), item.referent))

    if output.exists() and any(output.iterdir()):
        raise RuntimeError(
            f"Output directory is not empty: {output}. Use a clean directory."
        )
    output.mkdir(parents=True, exist_ok=True)

    manifest_entries: list[dict[str, object]] = []
    class_counts: Counter[str] = Counter()
    total_bytes = 0
    for record in scripts:
        assert record.source is not None
        target = output_path(record, instances, output)
        target.parent.mkdir(parents=True, exist_ok=True)
        source_text = record.source.decode("utf-8", errors="replace")
        target.write_text(source_text, encoding="utf-8", newline="\n")
        class_counts[record.class_name] += 1
        total_bytes += len(record.source)
        manifest_entries.append(
            {
                "class": record.class_name,
                "name": record.name,
                "referent": record.referent,
                "data_model_path": original_path(record, instances),
                "file": target.relative_to(manifest_path.parent).as_posix(),
                "source_bytes": len(record.source),
                "source_sha256": hashlib.sha256(record.source).hexdigest(),
            }
        )

    summary: dict[str, object] = {
        "format_version": 1,
        "place_file": place.name,
        "place_sha256": hashlib.sha256(place.read_bytes()).hexdigest(),
        "chunk_counts": chunk_counts,
        "script_counts": dict(sorted(class_counts.items())),
        "script_total": len(scripts),
        "source_bytes_total": total_bytes,
        "scripts": manifest_entries,
    }
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    return summary


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Extract readable Luau source files from a binary Roblox place"
    )
    parser.add_argument("place", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("manifest", type=Path)
    args = parser.parse_args()

    summary = export_scripts(
        args.place.resolve(), args.output.resolve(), args.manifest.resolve()
    )
    print(json.dumps({
        "script_counts": summary["script_counts"],
        "script_total": summary["script_total"],
        "source_bytes_total": summary["source_bytes_total"],
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
