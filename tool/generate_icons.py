#!/usr/bin/env python3
"""Generates crisp opaque RGB pixel-art App Icons for Android, iOS, and Store listings."""
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def write_png_rgb(path: str, width: int, height: int, rgb_bytes: bytes) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    raw = bytearray()
    stride = width * 3
    for y in range(height):
        raw.append(0)  # Filter type 0 (None)
        start = y * stride
        raw.extend(rgb_bytes[start : start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)  # 8-bit RGB (no alpha)
    idat = zlib.compress(bytes(raw), level=9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def hex_rgb(code: str) -> tuple[int, int, int]:
    code = code.lstrip("#")
    return (int(code[0:2], 16), int(code[2:4], 16), int(code[4:6], 16))


# 32x32 cozy pixel-art icon: warm cream wall + wooden desk + heart letter + sparkles
PALETTE = {
    ".": hex_rgb("#FFF4E0"),  # wall light
    ",": hex_rgb("#FCE6C2"),  # wall stripe
    "K": hex_rgb("#3E2723"),  # crisp outline
    "W": hex_rgb("#FFFDF8"),  # envelope white
    "S": hex_rgb("#F0DFC8"),  # envelope shadow
    "R": hex_rgb("#FF4D6D"),  # heart red
    "P": hex_rgb("#FF8FA3"),  # heart highlight
    "D": hex_rgb("#D99B66"),  # desk top
    "E": hex_rgb("#B37442"),  # desk front edge
    "B": hex_rgb("#7D4B26"),  # desk bottom shadow
    "Y": hex_rgb("#FFD43B"),  # sparkle star
    "C": hex_rgb("#6F4228"),  # coffee
    "G": hex_rgb("#4CAF50"),  # leaf
}

ICON_32 = [
    "..,..,..,..,..,..,..,..,..,..,..",
    "..,..,..,..,..,..,..,..,..,..,..",
    "..,..,Y.,..,..,..,..,..,..,..,..",
    "..,.,YYY,..,..,..,..,..,..,Y.,..",
    "..,..,Y.,..,..,..,..,..,.,YYY,..",
    "..,..,..,..,..,..,..,..,..,Y.,..",
    "..,..,..,..,..,..,..,..,..,..,..",
    "..,..,..KKKKKKKKKKKKKKKK..,..,..",
    "..,..,..KWWWWWWWWWWWWWWK..,..,..",
    "..,..,..KKWWWWWWWWWWWWKK..,..,..",
    "..,..,..KWKWWWWWWWWWWKWK..,..,..",
    "..,..,..KWWKWRRWWRRWKWWK..,..,..",
    "..,..,..KWWWKRPRRRRKWWWK..,..,..",
    "..,..,..KWWWWKRRRRKWWWWK..,..,..",
    "..,..,..KWWWKWWRRWWKWWWK..,..,..",
    "..,..,..KWWKWWWWWWWWKWWK..,..,..",
    "..,..,..KWKSSSSSSSSSSKWK..,..,..",
    "..,..,..KKSSSSSSSSSSSSKK..,..,..",
    "..,..,..KKKKKKKKKKKKKKKK..,..,..",
    "..,..,..,..,..,..,..,..,..,..,..",
    "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
    "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
    "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
    "DDDDDDDDKKKKKKKKKKKKKKKKDDDDDDDD",
    "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
    "EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE",
    "EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE",
    "EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE",
    "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
    "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
    "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
    "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
]

assert len(ICON_32) == 32
for idx, r in enumerate(ICON_32):
    assert len(r) == 32, f"Row {idx} len={len(r)}"


def render_icon(size: int) -> bytes:
    buf = bytearray(size * size * 3)
    for y in range(size):
        sy = min(31, (y * 32) // size)
        row = ICON_32[sy]
        for x in range(size):
            sx = min(31, (x * 32) // size)
            r, g, b = PALETTE[row[sx]]
            pos = (y * size + x) * 3
            buf[pos] = r
            buf[pos + 1] = g
            buf[pos + 2] = b
    return bytes(buf)


def render_widget_preview(width: int = 560, height: int = 280) -> bytes:
    wall = hex_rgb("#FFF4E0")
    stripe = hex_rgb("#FCE7C6")
    desk = hex_rgb("#D99B66")
    edge = hex_rgb("#B37442")
    pill = hex_rgb("#FFFAF0")
    accent = hex_rgb("#E06D53")
    outline = hex_rgb("#3E2723")

    buf = bytearray(width * height * 3)
    wall_h = 84
    edge_h = 20

    for y in range(height):
        for x in range(width):
            if y < wall_h:
                c = stripe if (x // 24) % 2 == 0 else wall
                if 20 <= x <= width - 20 and 16 <= y <= 66:
                    if x <= 23 or x >= width - 23 or y <= 19 or y >= 63:
                        c = accent
                    else:
                        c = pill
            elif y < height - edge_h:
                c = desk
            else:
                c = edge
            pos = (y * width + x) * 3
            buf[pos] = c[0]
            buf[pos + 1] = c[1]
            buf[pos + 2] = c[2]

    # Stamp 3 crisp mini heart-envelope pixel sprites on the preview desk
    heart_16 = [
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
    ]
    centers = [115, 280, 445]
    scale = 6  # 96x96
    top = wall_h + 42
    for cx in centers:
        left = cx - (16 * scale) // 2
        for sy in range(16):
            for sx in range(16):
                ch = heart_16[sy][sx]
                if ch == ".":
                    continue
                c = PALETTE.get(ch, outline)
                for dy in range(scale):
                    for dx in range(scale):
                        px = left + sx * scale + dx
                        py = top + sy * scale + dy
                        if 0 <= px < width and 0 <= py < height:
                            pos = (py * width + px) * 3
                            buf[pos] = c[0]
                            buf[pos + 1] = c[1]
                            buf[pos + 2] = c[2]
    return bytes(buf)


def main() -> None:
    # Store master icons
    write_png_rgb(os.path.join(ROOT, "assets/store/app_icon_1024.png"), 1024, 1024, render_icon(1024))
    write_png_rgb(os.path.join(ROOT, "assets/store/play_icon_512.png"), 512, 512, render_icon(512))

    # Android mipmap icons
    android_icons = {
        "android/app/src/main/res/mipmap-mdpi/ic_launcher.png": 48,
        "android/app/src/main/res/mipmap-hdpi/ic_launcher.png": 72,
        "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png": 96,
        "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png": 144,
        "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png": 192,
    }
    for rel, sz in android_icons.items():
        write_png_rgb(os.path.join(ROOT, rel), sz, sz, render_icon(sz))

    # Android widget picker preview image
    write_png_rgb(
        os.path.join(ROOT, "android/app/src/main/res/drawable-nodpi/widget_preview.png"),
        560,
        280,
        render_widget_preview(560, 280),
    )

    # iOS AppIcon set (all 15 slots, 100% opaque RGB)
    ios_dir = os.path.join(ROOT, "ios/Runner/Assets.xcassets/AppIcon.appiconset")
    ios_icons = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for name, sz in ios_icons.items():
        write_png_rgb(os.path.join(ios_dir, name), sz, sz, render_icon(sz))

    print("Generated all Android, iOS, widget preview, and store icons successfully!")


if __name__ == "__main__":
    main()
