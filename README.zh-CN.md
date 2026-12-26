<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · 简体中文 · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

这是一套最小配置，用来解决 Grok Bot 共享 Linux 电脑上**每次系统更新后 Tailscale 都会消失的问题**。它不使用 root 的 apt 软件包，也不使用 systemd，而是把官方静态二进制文件和 Tailscale 节点状态（state）放在会持久保留的 `$HOME`（`/home/box`）下。这样即使系统盘被替换，也只需**一条命令、无需重新认证**，就能以同一个节点恢复连接。

思路参考了 [dots-tailscale](https://github.com/abruption/dots-tailscale)，但不包含 SSH 服务器和通信 shim，只专注于让 Tailscale 持久保留。这是个人项目，并非 Tailscale 官方工具。

**适用版本：** Tailscale `1.106.6`（可用 `TAILSCALE_VERSION` 更改）。`install.sh` 会用 `pkgs.tailscale.com` 公布的 `.sha256` 校验压缩包。如果无法获取 `.sha256`，脚本会显示警告，并在不校验的情况下继续安装。另外，仅凭校验和一致并不能证明发布者的真实身份。

**测试环境：** 作者已在 Grok Bot 每月 30 美元的方案上测试通过。

## 为什么会消失

| 区域 | 系统更新时 | 内容示例 |
|---|---|---|
| `/`（`/usr`、`/var`、`/etc`） | **整体替换为新的基础镜像** | 用 apt 安装的 `tailscale`、`/var/lib/tailscale`、apt hold 设置、systemd 单元 |
| `/home/box`、`/workspace` | **原样保留** | 本仓库安装的二进制文件和 state |

apt hold 或官方 apt 软件源都无法避免这个问题，因为整个软件包数据库也会一起被替换。

## 功能

| 功能 | 说明 |
|---|---|
| 安装到主目录 | 将 `tailscale` / `tailscaled` 安装到 `~/.local/bin`（自动识别 amd64 / arm64） |
| 持久保存 state | 将 `--state` / `--statedir` 固定为 `~/.local/share/tailscale`（权限 `700`，state 文件为 `600`） |
| 幂等启动 | 如果 `tailscaled` 已在运行，只显示正在运行的进程并退出 |
| TUN → userspace 回退 | 在无法以 TUN 启动的环境中，改用 `--tun=userspace-networking` 重新启动 |
| 不接管 DNS | 首次 `up` 使用 `--accept-dns=false` |

## 文件位置

| 路径 | 作用 |
|---|---|
| `~/.local/bin/tailscale`、`~/.local/bin/tailscaled` | 官方二进制文件 |
| `~/.local/share/tailscale/` | 节点 state（**机密信息**） |
| `~/bin/start-tailscale` | 启动和恢复脚本 |
| `/var/run/tailscale/tailscaled.sock` | 套接字（位于系统盘，每次重新创建） |
| `/tmp/tailscaled.log` | 日志 |

## 首次安装和认证

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # 也可以使用 TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# 打开显示的登录 URL，批准这台机器
```

## 系统更新后恢复（一条命令）

```bash
~/bin/start-tailscale
```

由于 state 仍然保留，无需重新认证。只有当节点密钥已过期或被删除时，才需要重新执行 `up`。脚本不会自动启动，系统更新后需要有人运行这条命令。

## 安全与隐私

- `tailscaled.state` 包含节点的私钥。**切勿提交或分享**（已加入 `.gitignore`）。
- 不要把认证密钥、登录 URL、tailnet 名称或 Tailscale IP 粘贴到仓库或日志中。
- `tailscaled` 通过 `sudo` 运行。请注意，共享电脑上的其他代理也可以使用此节点的路由。
- 升级版本前，请先查看 Tailscale 的安全公告。

## 许可证

[MIT](LICENSE)
