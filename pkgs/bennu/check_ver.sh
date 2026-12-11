#!/usr/bin/env bash
# 检测 wt-5783/Bennu（ARM64 维护 fork）最新 Release 版本（含 rc 预发布版）
# 标签映射:
#   arm64-v0.6.2-rc.6-1 -> 0.6.2rc6.arm64.1
#   arm64-v0.6.2-1      -> 0.6.2.arm64.1
set -euo pipefail
python3 - <<'PY'
import json, os, re, urllib.request

headers = {"User-Agent": "arch-arm-repo", "Accept": "application/vnd.github+json"}
token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
if token:
    headers["Authorization"] = f"Bearer {token}"

req = urllib.request.Request(
    "https://api.github.com/repos/wt-5783/Bennu/releases?per_page=20",
    headers=headers,
)
with urllib.request.urlopen(req, timeout=20) as r:
    releases = json.load(r)

stage_ranks = {"alpha": 1, "beta": 2, "rc": 3, None: 4}
candidates = []
for rel in releases:
    if rel.get("draft"):
        continue
    tag = rel.get("tag_name") or ""
    m = re.match(
        r'^arm64-v(\d+)\.(\d+)\.(\d+)(?:-(alpha|beta|rc)\.?(\d+))?-(\d+)$',
        tag,
    )
    if not m:
        continue
    major, minor, patch = int(m.group(1)), int(m.group(2)), int(m.group(3))
    stage, stage_num, arm64_rev = m.group(4), int(m.group(5) or 0), int(m.group(6))
    key = (major, minor, patch, stage_ranks[stage], stage_num, arm64_rev)
    if stage:
        pkgver = f"{major}.{minor}.{patch}{stage}{stage_num}.arm64.{arm64_rev}"
    else:
        pkgver = f"{major}.{minor}.{patch}.arm64.{arm64_rev}"
    candidates.append((key, pkgver))

if not candidates:
    raise SystemExit("No matching arm64-v* release found")

candidates.sort(key=lambda x: x[0], reverse=True)
print(candidates[0][1])
PY
