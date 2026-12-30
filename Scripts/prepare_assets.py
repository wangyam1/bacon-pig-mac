#!/usr/bin/env python3
"""
Local asset preparation script for BaconPig macOS Native Port.

Downloads (or reads a local copy of) the official public Windows V1.0.3 release
from ApplePig Lab (https://github.com/ApplePiglab/applepiglab.github.io),
extracts its assets locally into Resources/assets/, and generates macOS icons
using built-in macOS CoreGraphics + iconutil (zero third-party Python packages).
"""

import argparse
import hashlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import urllib.request
import zlib
from pathlib import Path

UPSTREAM_URL = (
    "https://github.com/ApplePiglab/applepiglab.github.io/"
    "releases/download/v1.0.3/BaconPig-V1.0.3-Windows-Setup.exe"
)

OFFICE_THEMES = [
    "bacon", "matcha", "bear", "prince", "cream", "blue", "lavender", "night"
]
OFFICE_PARTS = [
    "body-o.png", "body-smile.png", "hand-left.png", "hand-right.png",
    "keyboard-bed.png", "keyboard-positions.png", "keyboard.png", "mouse.png",
]
TICKET_NAMES = [
    "嫩芽绿", "奶油黄", "晴空蓝", "彩虹镭射", "蜜桃橙", "燕麦奶白", "雾霾灰蓝", "浓抹茶",
    "桃桃晴空", "草莓奶绿", "香芋奶油", "蓝莓酸奶", "柠檬奶霜", "蜜桃布丁", "雾森抹茶", "晚霞牛奶",
    "草莓云朵", "春日甜心", "香芋星河", "柠檬月光", "抹茶梦境", "蜜桃奶糖", "森林奶霜", "晴日布丁",
    "爱马仕橙", "克莱因蓝", "皇家蓝", "酒红色", "幽绿色", "马尔斯绿", "深海蓝", "可可棕",
    "复古玫瑰", "黛蓝", "铜绿色", "蔚蓝海岸", "极光漫游", "春日原野", "杏桃奶酥", "午夜橘光",
    "落日海湾", "青瓷暖阳", "海盐玫瑰", "暮色花信",
]

ICON_GENERATOR_SWIFT = r'''
import AppKit
import CoreGraphics
import Foundation

let args = CommandLine.arguments
guard args.count == 5 else {
    fputs("Usage: swift icon_gen.swift <src_pig_png> <body_smile_png> <iconset_dir> <menubar_png>\n", stderr)
    exit(1)
}
let srcPigPath = args[1]
let bodySmilePath = args[2]
let iconsetDir = args[3]
let menubarPath = args[4]

func loadCGImage(_ path: String) -> CGImage? {
    guard let img = NSImage(contentsOfFile: path) else { return nil }
    var rect = NSRect(origin: .zero, size: img.size)
    return img.cgImage(forProposedRect: &rect, context: nil, hints: nil)
}

func savePNG(_ cg: CGImage, to path: String) throws {
    let rep = NSBitmapImageRep(cgImage: cg)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 1)
    }
    try data.write(to: URL(fileURLWithPath: path), options: .atomic)
}

func renderIcon(pig: CGImage, size: Int) -> CGImage? {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    ctx.interpolationQuality = .high
    let s = CGFloat(size)
    let margin = s * (100.0 / 1024.0)
    let cardRect = CGRect(x: margin, y: margin, width: s - 2 * margin, height: s - 2 * margin)
    let radius = s * (185.0 / 1024.0)
    let path = CGPath(roundedRect: cardRect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.setFillColor(CGColor(red: 1.0, green: 245.0/255.0, blue: 243.0/255.0, alpha: 1.0))
    ctx.addPath(path)
    ctx.fillPath()

    ctx.setStrokeColor(CGColor(red: 237.0/255.0, green: 161.0/255.0, blue: 174.0/255.0, alpha: 1.0))
    ctx.setLineWidth(max(1.0, s * (16.0 / 1024.0)))
    ctx.addPath(path)
    ctx.strokePath()

    let maxDim = s * (660.0 / 1024.0)
    let pw = CGFloat(pig.width), ph = CGFloat(pig.height)
    let scale = min(maxDim / max(1, pw), maxDim / max(1, ph))
    let dw = pw * scale, dh = ph * scale
    let drawRect = CGRect(x: (s - dw) * 0.5, y: (s - dh) * 0.5, width: dw, height: dh)
    ctx.draw(pig, in: drawRect)
    return ctx.makeImage()
}

func renderMenuBar(pig: CGImage, size: Int) -> CGImage? {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    ctx.interpolationQuality = .high
    let s = CGFloat(size)
    let maxDim = s * 0.90
    let pw = CGFloat(pig.width), ph = CGFloat(pig.height)
    let scale = min(maxDim / max(1, pw), maxDim / max(1, ph))
    let dw = pw * scale, dh = ph * scale
    ctx.draw(pig, in: CGRect(x: (s - dw) * 0.5, y: (s - dh) * 0.5, width: dw, height: dh))
    return ctx.makeImage()
}

guard let srcPig = loadCGImage(srcPigPath), let smile = loadCGImage(bodySmilePath) else {
    fputs("Failed to load source PNGs\n", stderr)
    exit(1)
}

try FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)
for sz in [16, 32, 128, 256, 512] {
    if let img1x = renderIcon(pig: srcPig, size: sz) {
        try savePNG(img1x, to: "\(iconsetDir)/icon_\(sz)x\(sz).png")
    }
    if let img2x = renderIcon(pig: srcPig, size: sz * 2) {
        try savePNG(img2x, to: "\(iconsetDir)/icon_\(sz)x\(sz)@2x.png")
    }
}
if let mb = renderMenuBar(pig: smile, size: 64) {
    try savePNG(mb, to: menubarPath)
}
'''


def find_7z() -> str:
    for candidate in ("7zz", "7z"):
        found = shutil.which(candidate)
        if found:
            return found
    sys.exit(
        "ERROR: 7-Zip (`7zz`) is required to unpack the upstream NSIS installer.\n"
        "Install it on macOS via: brew install sevenzip"
    )


def find_pe_overlay_offset(data: bytes) -> int:
    pe_off = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe_off : pe_off + 4] != b"PE\0\0":
        raise RuntimeError("Unexpected data.bin format (missing PE header)")
    _, num_sec = struct.unpack_from("<HH", data, pe_off + 4)
    opt_size = struct.unpack_from("<H", data, pe_off + 20)[0]
    sec_off = pe_off + 24 + opt_size
    max_end = 0
    for i in range(num_sec):
        o = sec_off + i * 40
        _, _, rsize, rptr = struct.unpack_from("<IIII", data, o + 8)
        max_end = max(max_end, rptr + rsize)
    return max_end


def sha256_key(rel_path: str) -> str:
    return hashlib.sha256(rel_path.encode("utf-8")).hexdigest()


def unpack_bpres(data_bin: Path, resources_dir: Path) -> int:
    raw_bin = data_bin.read_bytes()
    ov_off = find_pe_overlay_offset(raw_bin)
    ov = raw_bin[ov_off:]
    if ov[:8] != b"BPRES010":
        raise RuntimeError("Unsupported upstream resource pack header (expected BPRES010)")

    count = struct.unpack_from("<I", ov, 8)[0]
    entries = {}
    pos = 12
    for _ in range(count):
        key = ov[pos : pos + 32].hex()
        comp_len, uncomp_len = struct.unpack_from("<II", ov, pos + 32)
        pos += 40
        payload = zlib.decompress(ov[pos : pos + comp_len], -15)
        pos += comp_len
        if len(payload) != uncomp_len:
            raise RuntimeError(f"Corrupted asset entry {key}")
        entries[key] = payload

    resolved = {}

    def register(path: str) -> None:
        for variant in (path, path.lower()):
            k = sha256_key(variant)
            if k in entries and k not in resolved:
                resolved[k] = variant
                return

    for base in (
        "assets/manifest.json",
        "assets/playground-requests.json",
        "assets/bacon.ico",
        "assets/wood-tap.wav",
        "assets/focus-complete.wav",
        "assets/keyboard.wav",
        "assets/mouse.wav",
    ):
        register(base)

    manifest = json.loads(entries[sha256_key("assets/manifest.json")].decode("utf-8"))
    for item in manifest:
        for field in ("processed", "source"):
            val = item.get(field)
            if val:
                register(val)
                register(f"assets/HD/{os.path.basename(val)}")

    for pt in OFFICE_PARTS:
        register(f"assets/office/{pt}")
    for theme in OFFICE_THEMES:
        for pt in OFFICE_PARTS:
            register(f"assets/office/{theme}/{pt}")

    for seed in ("spring", "sun"):
        for stage in range(10):
            register(f"assets/garden/{seed}-{stage}.png")

    for tn in TICKET_NAMES:
        register(f"assets/tickets/{tn}.png")
    for idx in range(60):
        for pre in ("", "ticket-", "card-", "bg-"):
            register(f"assets/tickets/{pre}{idx}.png")
            register(f"assets/tickets/{pre}{idx:02d}.png")

    assets_root = resources_dir / "assets"
    if assets_root.exists():
        shutil.rmtree(assets_root)
    for k, rel in resolved.items():
        # Strip leading "assets/" so files land cleanly inside Resources/assets/
        sub = rel[len("assets/"):] if rel.startswith("assets/") else rel
        dest = assets_root / sub
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(entries[k])

    return len(resolved)


def generate_macos_icons(resources_dir: Path) -> None:
    src_pig = resources_dir / "assets" / "HD" / "来啦.png"
    body_smile = resources_dir / "assets" / "office" / "body-smile.png"
    iconset_dir = resources_dir / "AppIcon.iconset"
    icns_path = resources_dir / "AppIcon.icns"
    menubar_png = resources_dir / "menubar_icon.png"

    with tempfile.NamedTemporaryFile("w", suffix=".swift", delete=False) as tf:
        tf.write(ICON_GENERATOR_SWIFT)
        swift_script = Path(tf.name)
    try:
        subprocess.run(
            ["swift", str(swift_script), str(src_pig), str(body_smile), str(iconset_dir), str(menubar_png)],
            check=True,
        )
        subprocess.run(
            ["iconutil", "-c", "icns", str(iconset_dir), "-o", str(icns_path)],
            check=True,
        )
    finally:
        swift_script.unlink(missing_ok=True)
        shutil.rmtree(iconset_dir, ignore_errors=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="Prepare local assets for BaconPig macOS app.")
    parser.add_argument(
        "--installer",
        type=Path,
        help="Optional path to an already-downloaded BaconPig-V1.0.3-Windows-Setup.exe",
    )
    args = parser.parse_args()

    root_dir = Path(__file__).resolve().parent.parent
    resources_dir = root_dir / "Resources"
    resources_dir.mkdir(parents=True, exist_ok=True)

    seven_zip = find_7z()

    with tempfile.TemporaryDirectory(prefix="baconpig-assets-") as tmp:
        tmp_path = Path(tmp)
        if args.installer:
            installer_path = args.installer.expanduser().resolve()
            if not installer_path.is_file():
                sys.exit(f"ERROR: Installer not found: {installer_path}")
        else:
            installer_path = tmp_path / "BaconPig-V1.0.3-Windows-Setup.exe"
            print(f"==> Downloading upstream Windows V1.0.3 package from ApplePig Lab...")
            print(f"    {UPSTREAM_URL}")
            urllib.request.urlretrieve(UPSTREAM_URL, installer_path)

        extract_dir = tmp_path / "extracted"
        print("==> Extracting installer payload with 7-Zip...")
        subprocess.run(
            [seven_zip, "x", "-y", f"-o{extract_dir}", str(installer_path)],
            check=True,
            stdout=subprocess.DEVNULL,
        )

        data_bin = extract_dir / "$PLUGINSDIR" / "data.bin"
        if not data_bin.is_file():
            sys.exit("ERROR: Expected $PLUGINSDIR/data.bin not found in installer.")

        print("==> Unpacking assets into Resources/assets/...")
        count = unpack_bpres(data_bin, resources_dir)
        print(f"    Extracted {count} assets.")

        print("==> Generating macOS AppIcon.icns and menubar_icon.png...")
        generate_macos_icons(resources_dir)

    print("==> Done! You can now run ./Scripts/build_app.sh")


if __name__ == "__main__":
    main()
