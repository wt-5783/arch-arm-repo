# arch-arm-repo

[![Build](https://img.shields.io/github/actions/workflow/status/wt-5783/arch-arm-repo/build.yml?branch=main&style=flat-square&label=build)](https://github.com/wt-5783/arch-arm-repo/actions/workflows/build.yml)
[![aarch64](https://img.shields.io/badge/arch-aarch64%20(ARM64)-1793d1?style=flat-square&logo=arm&logoColor=white)](https://github.com/wt-5783/arch-arm-repo/releases/tag/repo-aarch64)
[![x86_64](https://img.shields.io/badge/arch-x86__64-555555?style=flat-square&logo=archlinux&logoColor=white)](https://github.com/wt-5783/arch-arm-repo/releases/tag/repo-x86_64)

以 **ARM64 (`aarch64`)** 为主力、同时提供 **`x86_64`** 预编译包的 Arch Linux 个人开源软件源（基于 GitHub Actions 原生 ARM64 Runner `ubuntu-24.04-arm` + `menci/archlinuxarm:base-devel`，以及 `ubuntu-latest` + `archlinux:base-devel` 自动检测上游更新并增量构建）。

## 收录软件包（全部为可公开分发的开源软件）

| 包名 | 协议 | 说明 |
| :--- | :--- | :--- |
| `antigravity-manager-pure-bin` | `CC-BY-NC-SA-4.0` | Antigravity Manager 零代理轻量版（上游 `am-v*` `.deb` 重打包） |
| `officecli-bin` | `Apache-2.0` | OfficeCLI 官方预编译二进制 |
| `storagesifter` | `MIT` | GPU 加速磁盘占用可视化工具（AUR 缺 `aarch64`） |
| `waynergy` | `MIT` | Wayland Synergy 客户端（AUR 缺 `aarch64`） |
| `sonobus` | `GPL-3.0-or-later` | 低延迟 P2P 音频流客户端（`wt-5783/sonobus` 维护 fork，含分数缩放与原生系统托盘） |
| `bennu` | `GPL-3.0-or-later` / `MIT` / `ISC` | Rust + Iced 编写的原生 Linux 桌面文件管理器（AUR 缺 `aarch64`） |
| `ocs-desktop-bin` | `MIT` | OCS Desktop 浏览器/用户脚本管理器（`wt-5783/ocs-desktop` 维护 fork，含 PR #113 `linux-arm64` 内置 Chromium 适配） |

## 接入方式（`/etc/pacman.conf`）

在 `/etc/pacman.conf` 末尾添加（使用 `$arch` 自动匹配当前设备的 `aarch64` 或 `x86_64`）：

```ini
[arch-arm-repo]
SigLevel = Optional TrustAll
Server = https://github.com/wt-5783/arch-arm-repo/releases/download/repo-$arch
```

> 兼容说明：`aarch64` 原先的 `https://github.com/wt-5783/arch-arm-repo/releases/download/repo` 地址仍会继续同步更新，已配置该地址的 ARM64 设备无需改动。

然后同步并更新即可：

```bash
sudo pacman -Syu
# 或使用 yay
yay
```

## 工作流说明

- **双架构并行构建**：`build-aarch64` 发布到 `repo`（并镜像到 `repo-aarch64`），`build-x86_64` 发布到 `repo-x86_64`。
- **定时增量检查**：每天北京时间 10:00 自动运行各包的 `check_ver.sh`，对比线上仓库数据库中的版本号，**仅在版本变化时才重新编译打包**。
- **自动同步仓库**：新版本打包并发布成功后，自动将更新后的 `PKGBUILD` 回写提交到 `main` 分支（带 `[skip ci]`）。
- **手动触发**：可在 GitHub Actions 页面点击 **Run workflow**，支持指定单个包目录名、选择目标架构（`all` / `aarch64` / `x86_64`）或勾选 `force_rebuild` 强制重建。
