#!/usr/bin/env python3
"""Writes Sources/ControllerKit/SDLControllerList.swift from SDL's src/joystick/controller_list.h.

Usage: tools/import-sdl-names.py <path to controller_list.h> <SDL release tag>

Keeps the controllers SDL names itself (the ones with a name in the list) and the PlayStation and Nintendo ones,
whose drivers name them. SDL is under the zlib license.
"""
import re
import sys
from pathlib import Path

KINDS = {
    "k_eControllerType_PS3Controller": "ps3",
    "k_eControllerType_PS4Controller": "ps4",
    "k_eControllerType_PS5Controller": "ps5",
    "k_eControllerType_SwitchProController": "switchPro",
}
ENTRY = re.compile(r'MAKE_CONTROLLER_ID\(\s*(0x[0-9a-fA-F]{4}),\s*(0x[0-9a-fA-F]{4})\s*\),\s*(k_eControllerType_\w+),\s*(NULL|"((?:[^"\\]|\\.)*)")')


def main() -> None:
    source, tag = Path(sys.argv[1]), sys.argv[2]
    lines = []
    seen = set()
    for match in ENTRY.finditer(source.read_text(encoding="utf-8")):
        vendor, product, kind, _, name = match.groups()
        key = (int(vendor, 16) << 16) | int(product, 16)
        swift_kind = KINDS.get(kind, "other")
        if key in seen or (name is None and swift_kind == "other"):
            continue
        seen.add(key)
        name_text = "nil" if name is None else '"' + name.replace("\\", "\\\\") + '"'
        lines.append(f"        0x{key:08x}: .init(.{swift_kind}, {name_text}),")
    out = Path(__file__).resolve().parent.parent / "Sources/ControllerKit/SDLControllerList.swift"
    out.write_text(
        "// Made by tools/import-sdl-names.py from SDL's src/joystick/controller_list.h, "
        f"{tag}. SDL is under the zlib license.\n"
        "// Don't edit by hand.\n\n"
        "extension SDLNames {\n"
        "    /// Vendor and product ID (0xVVVVPPPP) to the kind of controller and the name SDL gives it.\n"
        "    static let known: [UInt32: Known] = [\n" + "\n".join(lines) + "\n    ]\n}\n",
        encoding="utf-8",
    )
    print(f"{len(lines)} controllers written to {out}")


if __name__ == "__main__":
    main()
