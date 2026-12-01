#!/usr/bin/env bash
# 检测 Fopull-LLC/StorageSifter 最新 Release 版本
set -euo pipefail
python3 - <<'PY'
import json, os, urllib.request

headers = {"User-Agent": "arch-arm-repo", "Accept": "application/vnd.github+json"}
token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"

req = urllib.request.Request(
    "https://api.github.com/repos/Fopull-LLC/StorageSifter/releases/latest",
    headers=headers,
)
with urllib.request.urlopen(req, timeout=20) as r:
    rel = json.load(r)

print(rel["tag_name"].lstrip("v"))
PY
