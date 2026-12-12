# arch-arm-repo

基于 GitHub Actions（原生 ARM64 Runner `ubuntu-24.04-arm` + `menci/archlinuxarm:base-devel`）自动检测上游更新、增量编译打包并发布到 GitHub Releases 的 **Arch Linux ARM (`aarch64`)** 个人开源软件源。

## 收录软件包（全部为可公开分发的开源软件）

| 包名 | 协议 | 说明 |
| :--- | :--- | :--- |
| `antigravity-manager-pure-bin` | `CC-BY-NC-SA-4.0` | Antigravity Manager 零代理轻量版（上游 `am-v*` ARM64 `.deb` 重打包） |
| `officecli-bin` | `Apache-2.0` | OfficeCLI 官方预编译 ARM64 二进制 |
| `storagesifter` | `MIT` | GPU 加速磁盘占用可视化工具（AUR 缺 `aarch64`） |
| `waynergy` | `MIT` | Wayland Synergy 客户端（AUR 缺 `aarch64`） |
| `sonobus` | `GPL-3.0-or-later` | 低延迟 P2P 音频流客户端（`wt-5783/sonobus` ARM64/Denial fork，含分数缩放与原生系统托盘） |
| `bennu` | `GPL-3.0-or-later` / `MIT` / `ISC` | Rust + Iced 编写的原生 Linux 桌面文件管理器（AUR 缺 `aarch64`） |
| `agy-switch` | `CC-BY-NC-SA-4.0` | Antigravity 本地账号切换与用量看板（`wt-5783/agy-switch` ARM64/Denial fork，原生 `ksni` 托盘） |

## 接入方式（`/etc/pacman.conf`）

在 `/etc/pacman.conf` 末尾添加：

```ini
[arch-arm-repo]
SigLevel = Optional TrustAll
Server = https://github.com/wt-5783/arch-arm-repo/releases/download/repo
```

然后同步并更新即可：

```bash
sudo pacman -Syu
# 或使用 yay
yay
```

## 工作流说明

- **定时增量检查**：每天北京时间 10:00 自动运行各包的 `check_ver.sh`，对比线上 `repo` Release 数据库中的版本号，**仅在版本变化时才重新编译打包**。
- **自动同步仓库**：新版本打包并发布成功后，自动将更新后的 `PKGBUILD` 回写提交到 `main` 分支（带 `[skip ci]`）。
- **手动触发**：可在 GitHub Actions 页面点击 **Run workflow**，支持指定单个包目录名或勾选 `force_rebuild` 强制重建。
