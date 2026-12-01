#!/usr/bin/env bash
# 检测 lbjlaq/Antigravity-Manager 的 Pure Manager (am-v*) 最新版本，并确保存在 arm64.deb 资产
set -euo pipefail
python3 - <<'PY'
import json, os, urllib.request

headers = {"User-Agent": "arch-arm-repo", "Accept": "application/vnd.github+json"}
token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"

req = urllib.request.Request(
    "https://api.github.com/repos/lbjlaq/Antigravity-Manager/releases?per_page=30",
    headers=headers,
)
with urllib.request.urlopen(req, timeout=20) as r:
    releases = json.load(r)

for rel in releases:
    tag = rel.get("tag_name", "")
    if rel.get("draft") or rel.get("prerelease") or not tag.startswith("am-v"):
        continue
    ver = tag[len("am-v"):]
    expected = f"Antigravity.Manager_{ver}_arm64.deb"
    assets = {a.get("name") for a in rel.get("assets", [])}
    if expected in assets:
        print(ver)
        break
PY
