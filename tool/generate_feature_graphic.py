#!/usr/bin/env python3
"""Generates Google Play mandatory 1024x500 Feature Graphic in crisp pixel-art style."""
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def write_png_rgb(path: str, width: int, height: int, rgb_bytes: bytes) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    raw = bytearray()
    stride = width * 3
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(rgb_bytes[start : start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def hex_rgb(code: str) -> tuple[int, int, int]:
    code = code.lstrip("#")
    return (int(code[0:2], 16), int(code[2:4], 16), int(code[4:6], 16))


SPRITES = [
    # Coffee
    (
        {
            "K": hex_rgb("#3A241A"),
            "W": hex_rgb("#FFF8F0"),
            "S": hex_rgb("#E5D4C0"),
            "C": hex_rgb("#6F4228"),
            "L": hex_rgb("#9E6642"),
            "G": hex_rgb("#D9C5B2"),
        },
        [
            ".....G...G......",
            "....G...G.......",
            ".....G...G......",
            "................",
            "..KKKKKKKKKK....",
            ".KCCCCCCCCCCK...",
            ".KCLCCCCCCCWK...",
            ".KWWWWWWWWWWKKK.",
            ".KWWWWWWWWWWK.WK",
            ".KWWSSWWWWWWK.WK",
            ".KWWWWWWWWWWKKK.",
            ".KWWWWWWWWWWK...",
            "..KWWWWWWWWK....",
            "...KKKKKKKK.....",
            ".KKKKKKKKKKKK...",
            "..SSSSSSSSSS....",
        ],
    ),
    # Heart Letter
    (
        {
            "K": hex_rgb("#4A2E3B"),
            "W": hex_rgb("#FFFBF5"),
            "S": hex_rgb("#F2E2D2"),
            "R": hex_rgb("#FF4D6D"),
            "P": hex_rgb("#FF8FA3"),
        },
        [
            "................",
            "................",
            ".KKKKKKKKKKKKKK.",
            "KWWWWWWWWWWWWWWK",
            "KKWWWWWWWWWWWWKK",
            "KWKWWWWWWWWWWKWK",
            "KWWKWRRWWRRWKWWK",
            "KWWWKRPRRRRKWWWK",
            "KWWWWKRRRRKWWWWK",
            "KWWWKWWRRWWKWWWK",
            "KWWKWWWWWWWWKWWK",
            "KWKSSSSSSSSSSKWK",
            "KKSSSSSSSSSSSSKK",
            ".KKKKKKKKKKKKKK.",
            "................",
            "................",
        ],
    ),
    # Cheese Cat
    (
        {
            "K": hex_rgb("#3E2723"),
            "O": hex_rgb("#FFA94D"),
            "D": hex_rgb("#E67700"),
            "C": hex_rgb("#FFE8CC"),
            "P": hex_rgb("#FF8787"),
            "W": hex_rgb("#FFFFFF"),
        },
        [
            "..KK........KK..",
            ".KOOK......KOOK.",
            ".KOPK.KKKK.KPOK.",
            ".KOOOKODDOKOOOK.",
            ".KOOOOODDOOOOOK.",
            ".KOOOOOOOOOOOOK.",
            ".KOOKWOOOOOWKOK.",
            ".KOOKKOOOOOKKOK.",
            ".KOOPOOPPOOPOOK.",
            "..KOOCCCCCCOOOK.",
            "..KOOCCCCCCOOOK.",
            "...KOOCCCCOOK...",
            "...KOOKKKKOOK...",
            "...KWWK..KWWK...",
            "....KK....KK....",
            "................",
        ],
    ),
    # Four-leaf Clover
    (
        {
            "K": hex_rgb("#1F4E29"),
            "G": hex_rgb("#4CAF50"),
            "L": hex_rgb("#81C784"),
            "D": hex_rgb("#2E7D32"),
            "Y": hex_rgb("#C8E6C9"),
        },
        [
            "....KK....KK....",
            "...KLLK..KLLK...",
            "..KLGGK..KGGLK..",
            "..KGGGK..KGGGK..",
            "...KGGKKKKGGK...",
            "....KKGGGGKK....",
            "..KKGGGGGGGGKK..",
            ".KLGGGGYYGGGGLK.",
            ".KGGGGGGGGGGGGK.",
            "..KKGGGGGGGGKK..",
            "....KKGDDGKK....",
            "...KGGKDDKGGK...",
            "...KGGK.DKGGK...",
            "....KK..DK.KK...",
            "........DK......",
            ".......DDK......",
        ],
    ),
    # Strawberry Cake
    (
        {
            "K": hex_rgb("#4A2C2A"),
            "R": hex_rgb("#FF4D6D"),
            "G": hex_rgb("#40C057"),
            "W": hex_rgb("#FFFBF2"),
            "P": hex_rgb("#FFC2D1"),
            "Y": hex_rgb("#FFE599"),
        },
        [
            ".......GG.......",
            "......KRRK......",
            ".....KRRRRK.....",
            "......KKKK......",
            "...KKKKKKKKKK...",
            "..KWWWWWWWWWWK..",
            ".KWWWWWWWWWWWWK.",
            ".KWWPPWWWWPPWWK.",
            ".KYYYYYYYYYYYYK.",
            ".KRRRRRRRRRRRRK.",
            ".KWWWWWWWWWWWWK.",
            ".KYYYYYYYYYYYYK.",
            ".KYYYYYYYYYYYYK.",
            ".KKKKKKKKKKKKKK.",
            "..WWWWWWWWWWWW..",
            "................",
        ],
    ),
]

# Simple crisp 5x7 pixel font for "DOTDESK 16x16" banner title
FONT_5X7 = {
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
    "X": ["00000", "00000", "10001", "01010", "00100", "01010", "10001"],
    " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


def set_px(buf: bytearray, width: int, height: int, x: int, y: int, c: tuple[int, int, int]) -> None:
    if 0 <= x < width and 0 <= y < height:
        pos = (y * width + x) * 3
        buf[pos] = c[0]
        buf[pos + 1] = c[1]
        buf[pos + 2] = c[2]


def fill_rect(buf: bytearray, w: int, h: int, x0: int, y0: int, rw: int, rh: int, c: tuple[int, int, int]) -> None:
    for y in range(max(0, y0), min(h, y0 + rh)):
        for x in range(max(0, x0), min(w, x0 + rw)):
            pos = (y * w + x) * 3
            buf[pos] = c[0]
            buf[pos + 1] = c[1]
            buf[pos + 2] = c[2]


def main() -> None:
    w, h = 1024, 500
    wall = hex_rgb("#FFF4E0")
    stripe = hex_rgb("#FCE6C2")
    desk = hex_rgb("#D99B66")
    edge = hex_rgb("#B37442")
    shadow_edge = hex_rgb("#7D4B26")
    ink = hex_rgb("#3E2723")
    card = hex_rgb("#FFFDF8")
    accent = hex_rgb("#E06D53")
    drop = hex_rgb("#B97E4D")

    buf = bytearray(w * h * 3)
    wall_h = 220
    edge_h = 34
    bottom_shadow_h = 16

    for y in range(h):
        for x in range(w):
            if y < wall_h:
                c = stripe if (x // 32) % 2 == 0 else wall
            elif y < wall_h + 6:
                c = ink
            elif y < h - edge_h - bottom_shadow_h:
                c = desk
            elif y < h - bottom_shadow_h:
                c = edge
            else:
                c = shadow_edge
            pos = (y * w + x) * 3
            buf[pos] = c[0]
            buf[pos + 1] = c[1]
            buf[pos + 2] = c[2]

    # Top pixel title badge card
    bx, by, bw, bh = 162, 42, 700, 130
    fill_rect(buf, w, h, bx + 6, by + 8, bw, bh, hex_rgb("#D9B890"))
    fill_rect(buf, w, h, bx, by, bw, bh, ink)
    fill_rect(buf, w, h, bx + 6, by + 6, bw - 12, bh - 12, card)

    # Draw pixel title "DOTDESK 16X16" centered in badge
    text = "DOTDESK 16X16"
    scale = 8
    char_w = 6 * scale
    total_w = len(text) * char_w - scale
    tx = (w - total_w) // 2
    ty = by + (bh - 7 * scale) // 2
    for idx, ch in enumerate(text):
        glyph = FONT_5X7.get(ch, FONT_5X7[" "])
        color = accent if idx >= 8 else ink
        gx = tx + idx * char_w
        for gy, row in enumerate(glyph):
            for gx_i, bit in enumerate(row):
                if bit == "1":
                    fill_rect(buf, w, h, gx + gx_i * scale, ty + gy * scale, scale, scale, color)

    # Stamp 5 crisp 16x16 pixel sprites across the wooden desk
    sprite_scale = 9  # 144x144 each
    centers = [132, 322, 512, 702, 892]
    top_y = wall_h + 44

    for i, (pal, rows) in enumerate(SPRITES):
        left_x = centers[i] - (16 * sprite_scale) // 2
        # Soft pixel drop shadow on desk
        for sy in range(16):
            for sx in range(16):
                if rows[sy][sx] == ".":
                    continue
                fill_rect(
                    buf, w, h,
                    left_x + sx * sprite_scale,
                    top_y + sy * sprite_scale + 10,
                    sprite_scale,
                    sprite_scale,
                    drop,
                )
        # Actual pixels
        for sy in range(16):
            for sx in range(16):
                ch = rows[sy][sx]
                if ch == ".":
                    continue
                fill_rect(
                    buf, w, h,
                    left_x + sx * sprite_scale,
                    top_y + sy * sprite_scale,
                    sprite_scale,
                    sprite_scale,
                    pal[ch],
                )

    out_path = os.path.join(ROOT, "assets/store/play_feature_graphic_1024x500.png")
    write_png_rgb(out_path, w, h, bytes(buf))
    print(f"Generated feature graphic: {out_path}")


if __name__ == "__main__":
    main()
