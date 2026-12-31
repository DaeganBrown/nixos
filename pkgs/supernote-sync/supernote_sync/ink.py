"""Render the handwriting in a .mark file, following jya-dev/supernote-tool."""

import re
import struct
import zlib

# RATTA_RLE colour codes that are not already their own grey level
GREYS = {0x61: 0, 0x66: 0, 0x62: 255, 0x65: 255, 0x63: 0x9D, 0x9E: 0x9D, 0x64: 0xC9, 0xCA: 0xC9}


def block(data, address):
    size = struct.unpack_from("<I", data, address)[0]
    return data[address + 4: address + 4 + size]


def tags(raw):
    return {
        key.decode(): value.decode(errors="replace")
        for key, value in re.findall(rb"<([^:<>]+):([^<>]*)>", raw)
    }


def decode(stream, expected):
    pixels = bytearray()

    def run(colour, length):
        pixels.extend(bytes([GREYS.get(colour, colour)]) * min(length, expected - len(pixels)))

    held = None
    for colour, length in zip(stream[::2], stream[1::2]):
        if held:
            before, high = held
            held = None
            if colour == before:
                run(colour, 1 + length + (((high & 0x7F) + 1) << 7))
                continue
            run(before, ((high & 0x7F) + 1) << 7)
        if length == 0xFF:
            run(colour, 0x4000)
        elif length & 0x80:
            held = colour, length
        else:
            run(colour, length + 1)
    if held:
        colour, high = held
        gap = expected - len(pixels)
        run(colour, next(
            (size for shift in range(7, -1, -1)
             if (size := ((high & 0x7F) + 1) << shift) <= gap), 0,
        ))
    if len(pixels) != expected:
        raise ValueError(f"ink bitmap has {len(pixels)} pixels, expected {expected}")
    return bytes(pixels)


def png(rows):
    def chunk(kind, body):
        return (struct.pack(">I", len(body)) + kind + body
                + struct.pack(">I", zlib.crc32(kind + body)))

    header = struct.pack(">IIBBBBB", len(rows[0]), len(rows), 8, 0, 0, 0, 0)
    body = zlib.compress(b"".join(b"\0" + row for row in rows), 9)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", body) + chunk(b"IEND", b"")


def cropped(pixels, width, margin=20):
    """The rows around the ink, or None for a blank page."""
    rows = [pixels[start:start + width] for start in range(0, len(pixels), width)]
    inked = [number for number, row in enumerate(rows) if row.count(255) != width]
    if not inked:
        return None
    left = min(width - len(rows[n].lstrip(b"\xff")) for n in inked)
    right = max(len(rows[n].rstrip(b"\xff")) for n in inked)
    left, right = max(left - margin, 0), min(right + margin, width)
    top, bottom = max(inked[0] - margin, 0), inked[-1] + margin + 1
    return [row[left:right] for row in rows[top:bottom]]


def render(data):
    """One PNG for each page of a .mark file that has ink."""
    footer = tags(block(data, struct.unpack_from("<I", data, len(data) - 4)[0]))
    header = tags(block(data, int(footer["FILE_FEATURE"])))
    size = (1920, 2560) if header.get("APPLY_EQUIPMENT") == "N5" else (1404, 1872)
    images = []
    numbers = sorted(int(key[4:]) for key in footer if re.fullmatch(r"PAGE\d+", key))
    for number in numbers:
        page = tags(block(data, int(footer[f"PAGE{number}"])))
        if not int(page.get("MAINLAYER", "0")):
            continue
        layer = tags(block(data, int(page["MAINLAYER"])))
        if layer.get("LAYERPROTOCOL") != "RATTA_RLE" or not int(layer.get("LAYERBITMAP", "0")):
            continue
        width, height = size
        if page.get("ORIENTATION") in ("1090", "1270"):
            width, height = height, width
        rows = cropped(decode(block(data, int(layer["LAYERBITMAP"])), width * height), width)
        if rows:
            images.append(png(rows))
    return images
