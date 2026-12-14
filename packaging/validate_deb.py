#!/usr/bin/env python3
"""Check the exact contents and deployment metadata of a Shamsara DEB."""

import hashlib
import io
import pathlib
import plistlib
import re
import struct
import subprocess
import sys
import tarfile
import tempfile

TWEAKS = "Library/MobileSubstrate/DynamicLibraries"
BUNDLE = "Library/PreferenceBundles/ShamsaraPrefs.bundle"
LOADER = "Library/PreferenceLoader/Preferences/ShamsaraPrefs.plist"
FILES = {
    f"{TWEAKS}/Shamsara.dylib",
    f"{TWEAKS}/ShamsaraCalendar.dylib",
    f"{TWEAKS}/ShamsaraApplications.dylib",
    f"{TWEAKS}/ShamsaraNativeSettings.dylib",
    f"{TWEAKS}/Shamsara.plist",
    f"{TWEAKS}/ShamsaraCalendar.plist",
    f"{TWEAKS}/ShamsaraApplications.plist",
    f"{TWEAKS}/ShamsaraNativeSettings.plist",
    f"{BUNDLE}/ShamsaraPrefs",
    f"{BUNDLE}/Info.plist",
    f"{BUNDLE}/occasions.json",
    f"{BUNDLE}/en.lproj/Localizable.strings",
    f"{BUNDLE}/fa.lproj/Localizable.strings",
    LOADER,
}
ALLOWED_LIBRARIES = {
    "/usr/lib/libSystem.B.dylib",
    "/usr/lib/libobjc.A.dylib",
    "/usr/lib/libc++.1.dylib",
    "/System/Library/PrivateFrameworks/Preferences.framework/Preferences",
}
for framework in ("Foundation", "UIKit", "CoreFoundation", "CoreGraphics", "QuartzCore", "EventKit", "EventKitUI", "Photos"):
    ALLOWED_LIBRARIES.add(f"/System/Library/Frameworks/{framework}.framework/{framework}")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def validate_macho(file, preference_bundle=False):
    data = file.read_bytes()
    require(len(data) >= 32, f"{file.name}: Mach-O header")
    magic, cpu, subtype, file_type, count, size, _, _ = struct.unpack_from("<8I", data)
    require((magic, cpu, subtype) == (0xFEEDFACF, 0x0100000C, 0), f"{file.name}: expected thin ARM64")
    require(file_type == 6, f"{file.name}: unexpected Mach-O file type {file_type}")
    end = 32 + size
    require(end <= len(data), f"{file.name}: truncated load commands")
    position = 32
    deployment = None
    sdk = None
    signature = None
    libraries = []
    classic_dyld = False
    for _ in range(count):
        require(position + 8 <= end, f"{file.name}: truncated load command")
        command, length = struct.unpack_from("<II", data, position)
        require(length >= 8 and position + length <= end, f"{file.name}: bad load command size")
        require(command not in (0x80000033, 0x80000034), f"{file.name}: found modern dyld fixups or export trie")
        if command in (0x22, 0x80000022):
            classic_dyld = True
        if command == 0x32:
            platform, deployment, sdk = struct.unpack_from("<III", data, position + 8)
            require(platform == 2, f"{file.name}: expected device iOS platform")
        elif command == 0x25:
            deployment, sdk = struct.unpack_from("<II", data, position + 8)
        elif command == 0x1D:
            offset, length_signature = struct.unpack_from("<II", data, position + 8)
            require(length_signature >= 12 and offset + length_signature <= len(data), f"{file.name}: signature bounds")
            signature = data[offset:offset + length_signature]
        elif command in (0xC, 0x80000018, 0x8000001F, 0x20, 0x80000023):
            offset, = struct.unpack_from("<I", data, position + 8)
            require(24 <= offset < length, f"{file.name}: invalid install name offset")
            name = data[position + offset:position + length].split(b"\0", 1)[0].decode()
            libraries.append(name)
        position += length
    require(position == end, f"{file.name}: mismatched load-command size")
    require(classic_dyld and deployment == 0x0C0000, f"{file.name}: expected iOS 12.0 and classic dyld info")
    require(signature and signature.startswith(b"\xfa\xde\x0c\xc0"), f"{file.name}: missing embedded signature")
    require(libraries and set(libraries) <= ALLOWED_LIBRARIES, f"{file.name}: unexpected libraries {libraries}")
    require(any("UIKit.framework" in name for name in libraries), f"{file.name}: missing UIKit")
    if preference_bundle:
        require(any("Preferences.framework" in name for name in libraries), f"{file.name}: missing Preferences")
    print(f"{file.name}: thin arm64, device iOS 12.0, SDK load version {sdk >> 16}.{(sdk >> 8) & 255}, "
          "classic dyld info, embedded signature")
    print(f"  Linked: {', '.join(path.rsplit('/', 1)[-1] for path in libraries)}")


def field(package, name):
    return subprocess.check_output(["dpkg-deb", "-f", package, name], text=True).strip()


def validate(package):
    require(field(package, "Package") == "org.shamsara.calendar", "unexpected package identifier")
    require(field(package, "Architecture") == "iphoneos-arm", "unexpected Debian architecture")
    require(field(package, "Name") == "Shamsara" and field(package, "Section") == "Tweaks", "name or section")
    version = field(package, "Version")
    require(re.fullmatch(r"\d+\.\d+\.\d+(?:[-+~.][a-zA-Z0-9.+~]+)?", version), f"unexpected version {version}")
    depends = field(package, "Depends")
    require(all(token in depends for token in ("firmware (>= 12.0)", "firmware (<< 13.0)",
        "org.coolstar.libhooker | mobilesubstrate", "preferenceloader")), "missing dependency")
    print(f"{pathlib.Path(package).name}: {version}, iphoneos-arm")
    print(f"  Depends: {depends}")
    payload = subprocess.check_output(["dpkg-deb", "--fsys-tarfile", package])
    with tarfile.open(fileobj=io.BytesIO(payload)) as archive:
        for member in archive:
            require((member.isfile() or member.isdir()) and (member.uid, member.gid) == (0, 0) and
                    not member.mode & 0o7000, f"{member.name}: unexpected file type, mode or ownership")
            path = pathlib.PurePosixPath(member.name)
            require(not path.is_absolute() and ".." not in path.parts, f"{member.name}: invalid archive path")
    with tempfile.TemporaryDirectory() as directory:
        root = pathlib.Path(directory)
        subprocess.run(["dpkg-deb", "-R", package, directory], check=True)
        members = {str(path.relative_to(root)) for path in root.rglob("*") if path.is_file() and
                   path.relative_to(root).parts[0] != "DEBIAN"}
        icons = {f"{BUNDLE}/icon{theme}{scale}.png" for theme in ("", "-dark") for scale in ("", "@2x", "@3x")}
        require(members == FILES | icons, f"unexpected payload paths: {members ^ (FILES | icons)}")
        require(not ({"preinst", "postinst", "prerm", "postrm"} & {path.name for path in (root / "DEBIAN").iterdir()}),
                "package must install and remove without maintainer scripts")
        checks = {
            "Shamsara": ["com.apple.springboard"],
            "ShamsaraCalendar": ["com.apple.mobilecal"],
            "ShamsaraNativeSettings": ["com.apple.Preferences"],
            "ShamsaraApplications": ["com.apple.mobilesafari", "com.apple.reminders", "com.apple.MobileSMS",
                                 "com.apple.mobilephone", "com.apple.mobileslideshow", "com.apple.DocumentsApp", "com.apple.mobilecal"],
        }
        for name, identifiers in checks.items():
            raw = (root / TWEAKS / f"{name}.plist").read_bytes()
            if raw.startswith((b"bplist", b"<?xml")):
                require(plistlib.loads(raw) == {"Filter": {"Bundles": identifiers}}, f"{name}: injection filter")
            else:
                quoted = rb"\s*,\s*".join(b'"' + re.escape(identifier.encode()) + b'"' for identifier in identifiers)
                require(re.fullmatch(rb'\{\s*Filter\s*=\s*\{\s*Bundles\s*=\s*\(\s*' +
                     quoted + rb'\s*\);\s*\};\s*\}\s*', raw), f"{name}: injection filter")
            validate_macho(root / TWEAKS / f"{name}.dylib")
        info = plistlib.loads((root / BUNDLE / "Info.plist").read_bytes())
        require(info["CFBundleIdentifier"] == "org.shamsara.preferences" and info["MinimumOSVersion"] == "12.0",
                "preference bundle identifiers and minimum version")
        require(version.startswith(info["CFBundleShortVersionString"]) and
                version[len(info["CFBundleShortVersionString"]):len(info["CFBundleShortVersionString"])+1] in ("", "-", "+", "~"),
                "package and preference bundle version disagree")
        validate_macho(root / BUNDLE / "ShamsaraPrefs", preference_bundle=True)
        for icon in icons:
            raw = (root / icon).read_bytes()
            require(raw.startswith(b"\x89PNG\r\n\x1a\n") and raw[24] == 8, f"{icon}: expected 8-bit PNG")
            size = 87 if "@3x" in icon else 58 if "@2x" in icon else 29
            require(struct.unpack_from(">II", raw, 16) == (size, size), f"{icon}: incorrect dimensions")
    print(f"  Rootful layout, root ownership, four scoped filters, resources and script-free removal verified")
    print(f"  SHA256 {hashlib.sha256(pathlib.Path(package).read_bytes()).hexdigest()}")


if __name__ == "__main__":
    try:
        require(len(sys.argv) > 1, "Usage: validate_deb.py package.deb [debug.deb]")
        for argument in sys.argv[1:]:
            validate(argument)
    except (ValueError, KeyError, struct.error, subprocess.CalledProcessError) as error:
        sys.exit(f"Validation failed: {error}")
