#!/usr/bin/env python3
"""Normalize Theos dm.pl numeric ownership to iOS root:wheel on the build Mac."""

import gzip
import io
import pathlib
import subprocess
import sys
import tarfile


def owned_archive(contents):
    result = io.BytesIO()
    with tarfile.open(fileobj=io.BytesIO(contents)) as source, tarfile.open(fileobj=result, mode="w") as target:
        for member in source:
            if not (member.isfile() or member.isdir()):
                raise ValueError(f"Unexpected staged member: {member.name}")
            member.uid = member.gid = 0
            member.uname, member.gname = "root", "wheel"
            member.pax_headers = {}
            member.mode &= 0o777
            target.addfile(member, source.extractfile(member) if member.isfile() else None)
    return gzip.compress(result.getvalue(), compresslevel=9, mtime=0)


def deb_members(source):
    members = subprocess.check_output(["ar", "-t", source], text=True).splitlines()
    archives = ("control.tar.gz", "data.tar.gz")
    if members != ["debian-binary", *archives]:
        raise ValueError(f"Unexpected Theos packaging format: {members}")
    yield "debian-binary", b"2.0\n"
    for member in archives:
        contents = subprocess.check_output(["ar", "-p", source, member])
        yield member, owned_archive(contents)


def package(source, target):
    output = bytearray(b"!<arch>\n")
    for name, content in deb_members(source):
        output.extend(f"{name:<16}{0:<12}{0:<6}{0:<6}{'100644':<8}{len(content):<10}`\n".encode("ascii"))
        output.extend(content)
        if len(content) % 2:
            output.extend(b"\n")
    temporary = target.with_suffix(".tmp")
    temporary.write_bytes(output)
    temporary.replace(target)


if __name__ == "__main__":
    package(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))
