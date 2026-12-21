#!/usr/bin/env bash
# 检测 lbjlaq/Antigravity-Manager 的 Pure Manager (am-v*) 最新版本，并确保 arm64 与 amd64 的 .deb 资产均已上传完成
set -euo pipefail
python3 - <<'PY'
import json, os, urllib.request

headers = {"User-Agent": "arch-arm-repo", "Accept": "application/vnd.github+json"}
token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"

# 主仓库同时发布高频 v5.x 预发布版，按每页 100 条最多翻 3 页以免 am-v* 被挤出首页
for page in range(1, 4):
    req = urllib.request.Request(
        f"https://api.github.com/repos/lbjlaq/Antigravity-Manager/releases?per_page=100&page={page}",
        headers=headers,
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        releases = json.load(r)
    if not releases:
        break
    for rel in releases:
        tag = rel.get("tag_name", "")
        if rel.get("draft") or rel.get("prerelease") or not tag.startswith("am-v"):
            continue
        ver = tag[len("am-v"):]
        assets = {a.get("name") for a in rel.get("assets", [])}
        required = {
            f"Antigravity.Manager_{ver}_arm64.deb",
            f"Antigravity.Manager_{ver}_amd64.deb",
        }
        if required.issubset(assets):
            print(ver)
            raise SystemExit(0)
PY
