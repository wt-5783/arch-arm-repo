#!/usr/bin/env bash
# 检测 iOfficeAI/OfficeCLI 最新稳定版本（需同时含 officecli-linux-arm64 与 officecli-linux-x64 资产）
set -euo pipefail
python3 - <<'PY'
import json, os, urllib.request

headers = {"User-Agent": "arch-arm-repo", "Accept": "application/vnd.github+json"}
token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"

req = urllib.request.Request(
    "https://api.github.com/repos/iOfficeAI/OfficeCLI/releases/latest",
    headers=headers,
)
with urllib.request.urlopen(req, timeout=20) as r:
    rel = json.load(r)

assets = {a.get("name") for a in rel.get("assets", [])}
if {"officecli-linux-arm64", "officecli-linux-x64"}.issubset(assets):
    print(rel["tag_name"].lstrip("v"))
PY
