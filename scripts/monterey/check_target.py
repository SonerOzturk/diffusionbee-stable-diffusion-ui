"""Check the Intel deployment target of every Mach-O in the application."""

from pathlib import Path
import plistlib
import struct
import sys

TARGET = (12, 3, 1)
X86_64 = 0x01000007


def slices(binary, offset=0):
    binary.seek(offset)
    magic = binary.read(4)
    if magic in (b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf"):
        count, = struct.unpack(">I", binary.read(4))
        if not 0 < count < 32:  # Java class files use the same four-byte magic.
            return
        record = ">IIQQII" if magic.endswith(b"\xbf") else ">IIIII"
        entries = [struct.unpack(record, binary.read(struct.calcsize(record))) for _ in range(count)]
        for _, _, start, *_ in entries:
            yield from slices(binary, start)
        return
    if magic != b"\xcf\xfa\xed\xfe":
        return

    cpu, _, _, commands, _, _, _ = struct.unpack("<7I", binary.read(28))
    versions = []
    for _ in range(commands):
        cmd, size = struct.unpack("<II", binary.read(8))
        start = binary.tell()
        if cmd == 0x24:  # LC_VERSION_MIN_MACOSX
            version, = struct.unpack("<I", binary.read(4))
            versions.append(version)
        elif cmd == 0x32:  # LC_BUILD_VERSION
            platform, version = struct.unpack("<II", binary.read(8))
            if platform == 1:
                versions.append(version)
        binary.seek(start + size - 8)
    yield cpu, [(v >> 16, (v >> 8) & 255, v & 255) for v in versions]


def check_app(app):
    with (app / "Contents/Info.plist").open("rb") as properties:
        minimum = plistlib.load(properties)["LSMinimumSystemVersion"]
    if minimum != ".".join(map(str, TARGET)):
        raise SystemExit(f"Unexpected minimum macOS version: {minimum}")

    count = 0
    failures = []
    for file in app.rglob("*"):
        if file.is_symlink() or not file.is_file():
            continue
        with file.open("rb") as binary:
            architectures = dict(slices(binary))
        if not architectures:
            continue
        count += 1
        targets = architectures.get(X86_64)
        if targets is None or any(version > TARGET for version in targets):
            failures.append(f"{file.relative_to(app)}: {targets or 'no Intel slice'}")
    if not count or failures:
        raise SystemExit("\n".join(failures) or "No Mach-O files found")
    print(f"Validated {count} Mach-O files for Intel macOS {minimum}")


if __name__ == "__main__":
    check_app(Path(sys.argv[1]))
