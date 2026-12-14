#!/usr/bin/env python3
"""Dependency-free checks matching the static parts of the device validator."""
import json
import pathlib
import sys


def require(condition, message):
    if not condition:
        raise ValueError(message)


def text(value, maximum):
    return isinstance(value, str) and 0 < len(value.encode("utf-16-le")) // 2 <= maximum and all(
        ord(character) >= 32 and ord(character) != 127 for character in value
    )


def validate(path):
    raw = pathlib.Path(path).read_bytes()
    require(len(raw) <= 256 * 1024, "dataset exceeds 256 KiB")
    data = json.loads(raw)
    require(type(data["schema"]) is int and data["schema"] == 1, "schema")
    require(text(data["version"], 60) and text(data["source"], 300), "version or source")
    require(isinstance(data["occasions"], list) and len(data["occasions"]) <= 900, "occasions")
    identifiers = set()
    for row in data["occasions"]:
        identifier = row["id"]
        require(text(identifier, 80) and identifier not in identifiers, f"invalid or duplicate ID {identifier}")
        identifiers.add(identifier)
        require(text(row["en"], 140) and text(row["fa"], 140), f"{identifier}: localized titles")
        category = row["category"]
        status = row.get("status")
        month, day, year = row["month"], row["day"], row.get("year")
        require(category in ("official", "national", "cultural", "religious", "personal"), f"{identifier}: category")
        require("status" not in row or status in ("confirmed", "estimated", "traditional"), f"{identifier}: status")
        require(type(month) is int and 1 <= month <= 12, f"{identifier}: month")
        require(type(day) is int and 1 <= day <= (31 if month <= 6 else 30), f"{identifier}: day")
        require("year" not in row or (type(year) is int and 1200 <= year <= 1700), f"{identifier}: year")
        if category in ("official", "religious"):
            require(year is not None and status in ("confirmed", "estimated"), f"{identifier}: dated entry required")
        if category == "official":
            require(status == "confirmed", f"{identifier}: official status")
    print(f"{path}: {len(identifiers)} unique records validated")


if __name__ == "__main__":
    try:
        for path in sys.argv[1:]:
            validate(path)
    except (ValueError, KeyError, TypeError) as error:
        sys.exit(f"Invalid dataset: {error}")
