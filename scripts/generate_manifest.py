import hashlib
import json
import os

FILES_TO_HASH = [
    "contract.yaml",
    "scripts/gate_check.sh",
    ".github/workflows/gate_check.yml"
]

def normalize_newlines(content: bytes) -> bytes:
    """Normalize CRLF to LF so Windows checkouts and CI (LF) agree."""
    return content.replace(b"\r\n", b"\n")

def generate_manifest():
    manifest = {}
    for file_path in FILES_TO_HASH:
        if os.path.exists(file_path):
            with open(file_path, "rb") as f:
                file_hash = hashlib.sha256(normalize_newlines(f.read())).hexdigest()
                manifest[file_path] = file_hash
    
    with open("manifest.json", "w") as f:
        json.dump(manifest, f, indent=2)
    print(" manifest.json 已生成")

if __name__ == "__main__":
    generate_manifest()
