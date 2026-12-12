# arch-arm-repo（以 ARM64 为侧重的 Arch 双架构软件源：aarch64 & x86_64）

以 **ARM64 (`aarch64`)** 为侧重、同时提供 **`x86_64`** 预编译包的 Arch Linux 个人开源软件源（基于 GitHub Actions 原生 ARM64 Runner `ubuntu-24.04-arm` + `menci/archlinuxarm:base-devel`，以及 `ubuntu-latest` + `archlinux:base-devel` 自动检测上游更新、增量编译打包并发布到 GitHub Releases）。

## 收录软件包（全部为可公开分发的开源软件）

| 包名 | 协议 | 说明 |
| :--- | :--- | :--- |
| `antigravity-manager-pure-bin` | `CC-BY-NC-SA-4.0` | Antigravity Manager 零代理轻量版（上游 `am-v*` `.deb` 重打包，支持 `aarch64` / `x86_64`） |
| `officecli-bin` | `Apache-2.0` | OfficeCLI 官方预编译二进制（支持 `aarch64` / `x86_64`） |
| `storagesifter` | `MIT` | GPU 加速磁盘占用可视化工具（AUR 缺 `aarch64`） |
| `waynergy` | `MIT` | Wayland Synergy 客户端（AUR 缺 `aarch64`） |
| `sonobus` | `GPL-3.0-or-later` | 低延迟 P2P 音频流客户端（`wt-5783/sonobus` 维护 fork，含分数缩放与原生系统托盘） |
| `bennu` | `GPL-3.0-or-later` / `MIT` / `ISC` | Rust + Iced 编写的原生 Linux 桌面文件管理器（AUR 缺 `aarch64`） |
| `agy-switch` | `CC-BY-NC-SA-4.0` | Antigravity 本地账号切换与用量看板（`wt-5783/agy-switch` 维护 fork，原生 `ksni` 托盘） |

## 接入方式（`/etc/pacman.conf`）

在 `/etc/pacman.conf` 末尾添加（使用 `$arch` 自动匹配当前设备的 `x86_64` 或 `aarch64`）：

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
