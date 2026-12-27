#!/usr/bin/env python3
"""Verify that manifest.json matches the SHA-256 of the trust-root files."""
import hashlib
import json
import sys

with open("manifest.json", "r", encoding="utf-8") as f:
    manifest = json.load(f)

failed = []
for path, expected in manifest.items():
    try:
        with open(path, "rb") as f:
            actual = hashlib.sha256(f.read().replace(b"\r\n", b"\n")).hexdigest()
    except OSError as exc:
        failed.append(f"  {path}: cannot read ({exc})")
        continue
    if actual != expected:
        failed.append(f"  {path}: expected {expected}, got {actual}")

if failed:
    print("错误：manifest.json 校验失败：")
    print("\n".join(failed))
    sys.exit(1)
print(" manifest.json 校验通过")
