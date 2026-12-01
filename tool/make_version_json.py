"""Writes the update manifest the in-app updater reads (version.json)."""
import json
import sys

code, name, size, sha, out = sys.argv[1:6]
log = open("CHANGELOG_AR.txt", encoding="utf-8").read().strip()
manifest = {
    "versionCode": int(code),
    "versionName": name,
    "apkUrl": "https://github.com/bouslashabab-ui/mithan/releases/download/v1.0.0/mithan-v1.0.0.apk",
    "size": int(size),
    "sha256": sha,
    "changelogAr": log,
}
with open(out, "w", encoding="utf-8") as f:
    json.dump(manifest, f, ensure_ascii=False, indent=1)
print("wrote", out, manifest["versionCode"])
