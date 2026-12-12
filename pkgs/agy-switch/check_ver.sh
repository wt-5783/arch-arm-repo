#!/usr/bin/env bash
# 检测 wt-5783/agy-switch（ARM64/Denial 维护 fork）最新正式 Release 版本
# 标签格式: arm64-v<上游版本>-<修订号> -> Arch pkgver: <上游版本>.arm64.<修订号>
set -euo pipefail
python3 - <<'PY'
import json, os, urllib.request

headers = {"User-Agent": "arch-arm-repo", "Accept": "application/vnd.github+json"}
token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"

req = urllib.request.Request(
    "https://api.github.com/repos/wt-5783/agy-switch/releases/latest",
    headers=headers,
)
with urllib.request.urlopen(req, timeout=20) as r:
    rel = json.load(r)

tag = rel["tag_name"]
if tag.startswith("arm64-v") and "-" in tag[len("arm64-v"):]:
    ver, rev = tag[len("arm64-v"):].rsplit("-", 1)
    print(f"{ver}.arm64.{rev}")
else:
    print(tag.lstrip("v"))
PY
