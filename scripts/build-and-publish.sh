#!/usr/bin/env bash
# 在 ARM64 Arch Linux 容器内执行：
#   1. 确保固定 Release (TAG=repo) 存在并下载现有 pacman 数据库
#   2. 遍历 pkgs/* 检测上游版本，按需增量构建 .pkg.tar.zst
#   3. 更新 pacman 数据库（展开软链接为实体文件）、清理旧版本 asset 并上传 Release
set -euo pipefail

REPO_NAME="${REPO_NAME:-arch-arm-repo}"
RELEASE_TAG="${RELEASE_TAG:-repo}"
FORCE_REBUILD="${FORCE_REBUILD:-false}"
TARGET_PKG="${TARGET_PKG:-}"
WORKSPACE="${GITHUB_WORKSPACE:-$(cd "$(dirname "$0")/.." && pwd)}"
WORK_DIR="$WORKSPACE/.repo_work"
NEW_PKGS_DIR="$WORK_DIR/new_pkgs"

mkdir -p "$WORK_DIR" "$NEW_PKGS_DIR" "$WORK_DIR/stage"
chown -R builder:builder "$WORKSPACE"

echo "==> [1/4] 确保 GitHub Release '${RELEASE_TAG}' 存在并拉取现有数据库"
if ! gh release view "$RELEASE_TAG" >/dev/null 2>&1; then
  gh release create "$RELEASE_TAG" \
    --title "Arch Linux ARM (aarch64) Pacman Repository" \
    --notes "Automated pacman repository built by GitHub Actions (ubuntu-24.04-arm). Do not delete this release tag."
fi

gh release download "$RELEASE_TAG" -D "$WORK_DIR" -p "${REPO_NAME}.db.tar.gz" --clobber 2>/dev/null || true
gh release download "$RELEASE_TAG" -D "$WORK_DIR" -p "${REPO_NAME}.files.tar.gz" --clobber 2>/dev/null || true

# 解析现有数据库中的 pkgname -> pkgver-pkgrel 映射
EXISTING_VERS_FILE="$WORK_DIR/existing_versions.txt"
: > "$EXISTING_VERS_FILE"
if [ -f "$WORK_DIR/${REPO_NAME}.db.tar.gz" ]; then
  python3 - "$WORK_DIR/${REPO_NAME}.db.tar.gz" "$EXISTING_VERS_FILE" <<'PY'
import sys, tarfile

db_path, out_path = sys.argv[1], sys.argv[2]
versions = {}
with tarfile.open(db_path, "r:*") as tf:
    for m in tf.getmembers():
        if m.isfile() and m.name.endswith("/desc"):
            text = tf.extractfile(m).read().decode("utf-8", "ignore")
            lines = text.splitlines()
            name = ver = None
            for i, line in enumerate(lines):
                if line == "%NAME%" and i + 1 < len(lines):
                    name = lines[i + 1].strip()
                elif line == "%VERSION%" and i + 1 < len(lines):
                    ver = lines[i + 1].strip()
            if name and ver:
                versions[name] = ver

with open(out_path, "w") as f:
    for k, v in sorted(versions.items()):
        f.write(f"{k} {v}\n")
PY
  echo "现有仓库已收录包："
  cat "$EXISTING_VERS_FILE" || true
fi

# 获取现有 Release 的全部 asset 名称，用于后续清理同包名旧文件
EXISTING_ASSETS_FILE="$WORK_DIR/existing_assets.txt"
gh release view "$RELEASE_TAG" --json assets --jq '.assets[].name' > "$EXISTING_ASSETS_FILE" 2>/dev/null || : > "$EXISTING_ASSETS_FILE"

echo "==> [2/4] 检测版本并增量构建"
BUILT_PKGS=()
FAILED_PKGS=()
UPDATED_PKGBUILDS=()

for dir in "$WORKSPACE"/pkgs/*/; do
  [ -f "${dir}PKGBUILD" ] || continue
  pkg_dir_name="$(basename "$dir")"

  if [ -n "$TARGET_PKG" ] && [ "$pkg_dir_name" != "$TARGET_PKG" ]; then
    continue
  fi

  echo ""
  echo "============================================================"
  echo "处理包目录: $pkg_dir_name"
  echo "============================================================"

  # 读取 PKGBUILD 中当前的 pkgname / pkgver / pkgrel
  PKG_NAME="$(bash -c "source '${dir}PKGBUILD'; printf '%s' \"\${pkgname[0]}\"")"
  CUR_VER="$(bash -c "source '${dir}PKGBUILD'; printf '%s' \"\$pkgver\"")"
  CUR_REL="$(bash -c "source '${dir}PKGBUILD'; printf '%s' \"\$pkgrel\"")"
  NEW_VER="$CUR_VER"
  NEW_REL="$CUR_REL"

  # 如果存在 check_ver.sh，查询上游最新版本
  if [ -x "${dir}check_ver.sh" ] || [ -f "${dir}check_ver.sh" ]; then
    DETECTED="$(bash "${dir}check_ver.sh" 2>/dev/null | head -n 1 | tr -d '[:space:]' || true)"
    if [ -n "$DETECTED" ]; then
      echo "  上游最新版本: $DETECTED (PKGBUILD 当前: $CUR_VER)"
      if [ "$DETECTED" != "$CUR_VER" ]; then
        NEW_VER="$DETECTED"
        NEW_REL="1"
      fi
    else
      echo "  ⚠️  check_ver.sh 未返回版本号，沿用 PKGBUILD 当前版本 $CUR_VER"
    fi
  fi

  TARGET_FULL_VER="${NEW_VER}-${NEW_REL}"
  REPO_CUR_VER="$(awk -v p="$PKG_NAME" '$1 == p {print $2}' "$EXISTING_VERS_FILE")"

  echo "  目标版本: ${PKG_NAME} ${TARGET_FULL_VER} | 线上仓库版本: ${REPO_CUR_VER:-<未发布>}"

  if [ "$FORCE_REBUILD" != "true" ] && [ "$REPO_CUR_VER" = "$TARGET_FULL_VER" ]; then
    echo "  ✔ 已是最新，跳过构建。"
    continue
  fi

  # 准备隔离的构建副本，防止失败污染原 PKGBUILD
  STAGE_DIR="$WORK_DIR/stage/$pkg_dir_name"
  rm -rf "$STAGE_DIR"
  cp -a "$dir" "$STAGE_DIR"

  if [ "$NEW_VER" != "$CUR_VER" ]; then
    sed -i "s/^pkgver=.*/pkgver=${NEW_VER}/" "$STAGE_DIR/PKGBUILD"
    sed -i "s/^pkgrel=.*/pkgrel=${NEW_REL}/" "$STAGE_DIR/PKGBUILD"
  fi
  chown -R builder:builder "$STAGE_DIR"

  echo "  -> 开始使用 builder 用户执行 makepkg..."
  if su - builder -c "cd '$STAGE_DIR' && makepkg -s --noconfirm --clean"; then
    built_files=("$STAGE_DIR"/*.pkg.tar.*)
    found_any=0
    for bf in "${built_files[@]}"; do
      [ -f "$bf" ] || continue
      case "$bf" in
        *-debug-*.pkg.tar.*) continue ;;
      esac
      cp -f "$bf" "$NEW_PKGS_DIR/"
      echo "  ✔ 构建成功: $(basename "$bf")"
      found_any=1
    done
    if [ "$found_any" = "1" ]; then
      BUILT_PKGS+=("$PKG_NAME")
      # 仅在构建成功后才把更新后的 PKGBUILD 回写到仓库目录
      if [ "$NEW_VER" != "$CUR_VER" ]; then
        cp -f "$STAGE_DIR/PKGBUILD" "${dir}PKGBUILD"
        UPDATED_PKGBUILDS+=("$pkg_dir_name:$CUR_VER->$NEW_VER")
      fi
    else
      echo "  ✘ 未找到产出的包文件"
      FAILED_PKGS+=("$PKG_NAME")
    fi
  else
    echo "  ✘ 构建失败: $PKG_NAME"
    FAILED_PKGS+=("$PKG_NAME")
  fi
done

echo ""
echo "==> [3/4] 更新 pacman 数据库并发布到 Release '${RELEASE_TAG}'"
shopt -s nullglob
NEW_PKG_FILES=("$NEW_PKGS_DIR"/*.pkg.tar.*)
shopt -u nullglob

if [ ${#NEW_PKG_FILES[@]} -eq 0 ]; then
  echo "没有任何新构建的包需要发布。"
else
  # 更新 repo 数据库（-R 自动替换旧版本条目）
  cd "$WORK_DIR"
  repo-add -R "${REPO_NAME}.db.tar.gz" "${NEW_PKG_FILES[@]}"

  # 【关键避坑】GitHub Releases 不支持软链接，必须将 .db / .files 复制为实体文件
  rm -f "${REPO_NAME}.db" "${REPO_NAME}.files"
  cp -f "${REPO_NAME}.db.tar.gz" "${REPO_NAME}.db"
  cp -f "${REPO_NAME}.files.tar.gz" "${REPO_NAME}.files"

  # 清理同包名旧版本 asset（避免 Release 堆积历史旧包）
  for new_pkg in "${NEW_PKG_FILES[@]}"; do
    new_base="$(basename "$new_pkg")"
    pkg_name_in_meta="$(bsdtar -xOf "$new_pkg" .PKGINFO | awk -F' = ' '$1=="pkgname"{print $2; exit}')"
    while IFS= read -r old_asset; do
      [ -n "$old_asset" ] || continue
      [ "$old_asset" = "$new_base" ] && continue
      # 精确匹配 ^<pkgname>-<ver>-<rel>-<arch>.pkg.tar.*
      if [[ "$old_asset" =~ ^${pkg_name_in_meta}-[^-]+-[^-]+-(aarch64|any)\.pkg\.tar\. ]]; then
        echo "  -> 删除 Release 中旧包: $old_asset"
        gh release delete-asset "$RELEASE_TAG" "$old_asset" -y || true
      fi
    done < "$EXISTING_ASSETS_FILE"
  done

  echo "  -> 上传新包与更新后的仓库数据库..."
  gh release upload "$RELEASE_TAG" \
    "${NEW_PKG_FILES[@]}" \
    "${REPO_NAME}.db" \
    "${REPO_NAME}.db.tar.gz" \
    "${REPO_NAME}.files" \
    "${REPO_NAME}.files.tar.gz" \
    --clobber
  echo "  ✔ Release '${RELEASE_TAG}' 更新完成！"
fi

echo ""
echo "==> [4/4] 构建汇总"
echo "  新构建并发布: ${BUILT_PKGS[*]:-无}"
echo "  版本自动推进: ${UPDATED_PKGBUILDS[*]:-无}"
echo "  构建失败列表: ${FAILED_PKGS[*]:-无}"

if [ ${#FAILED_PKGS[@]} -gt 0 ]; then
  exit 1
fi
