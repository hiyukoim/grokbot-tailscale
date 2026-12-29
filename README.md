<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center">English · <a href="docs/readme/README.ja.md">日本語</a> · <a href="docs/readme/README.ko.md">한국어</a> · <a href="docs/readme/README.zh-CN.md">简体中文</a> · <a href="docs/readme/README.de.md">Deutsch</a> · <a href="docs/readme/README.fr.md">Français</a> · <a href="docs/readme/README.pt-BR.md">Português (Brasil)</a> · <a href="docs/readme/README.es.md">Español</a> · <a href="docs/readme/README.id.md">Bahasa Indonesia</a> · <a href="docs/readme/README.vi.md">Tiếng Việt</a> · <a href="docs/readme/README.tr.md">Türkçe</a></p>

A minimal setup that keeps **Tailscale from disappearing every time the OS is updated** on Grok Bot's shared Linux computer. It uses no root apt packages and no systemd. The official static binaries and the Tailscale node state live under `$HOME` (`/home/box`), which persists, so even after the OS disk is replaced you can come back as the same node with **one command and no re-authentication**.

It borrows its approach from [dots-tailscale](https://github.com/abruption/dots-tailscale), but includes no SSH server or proxy shim and does only one thing: keep Tailscale persistent. This is a personal project, not an official Tailscale tool.

**Version covered:** Tailscale `1.106.6` (change it with `TAILSCALE_VERSION`). `install.sh` checks the archive against the `.sha256` published on `pkgs.tailscale.com`. If the `.sha256` can't be fetched, it prints a warning and continues without the check. A matching checksum alone does not prove who published the file.

**Tested on:** Grok Bot's $30/month plan, by the author.

## Why it disappears

| Area | On an OS update | What lives there |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Replaced entirely with a new base image** | `tailscale` installed with apt, `/var/lib/tailscale`, apt hold settings, systemd units |
| `/home/box`, `/workspace` | **Kept as is** | The binaries and state this repo installs |

An apt hold or the official apt repository can't prevent this, because the whole package database is replaced too.

## Features

| Feature | What it does |
|---|---|
| Install under home | Puts `tailscale` / `tailscaled` in `~/.local/bin` (detects amd64 / arm64) |
| Persistent state | Fixes `--state` / `--statedir` to `~/.local/share/tailscale` (`700`, state file `600`) |
| Idempotent start | If `tailscaled` is already running, it only shows the running process and exits |
| TUN → userspace fallback | Where `tailscaled` can't start with TUN, restarts it with `--tun=userspace-networking` |
| Watchdog | `tailscale-keepalive` checks every 20 s, restarts `tailscaled` if it dies, and makes the kernel less likely to kill it when memory runs out |
| Leaves DNS alone | The first `up` uses `--accept-dns=false` |

## Layout

| Path | Role |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Official binaries |
| `~/.local/share/tailscale/` | Node state (**secret**) |
| `~/bin/start-tailscale` | Start and recovery helper |
| `~/bin/tailscale-keepalive` | Watchdog |
| `~/bin/npm-sh` | Optional npm script shell that starts the watchdog |
| `/var/run/tailscale/tailscaled.sock` | Socket (on the OS side, recreated each time) |
| `/tmp/tailscaled.log` | Log |

## First install and sign-in

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # or: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Open the login URL it prints and approve this machine
```

## After an OS update (one command)

```bash
~/bin/tailscale-keepalive
```

The state is still there, so you don't need to authenticate again. Run `up` again only if the node key has expired or been deleted. It prints `tailscale: Running` once Tailscale is usable, and is safe to run any time.

## Starting automatically

The computer has no systemd and no boot hook for users. With `./install.sh --autostart`, `~/.npmrc` gets `script-shell=~/bin/npm-sh` (written as a full path). A bot's npm-based connectors start when the bot wakes, and that starts the watchdog too. Until a bot with such a connector wakes, Tailscale stays off. This applies to every `npm` / `npx` command you run; to undo it, delete that line.

## Security and privacy

- `tailscaled.state` contains the node's private key. **Never commit or share it** (it is already in `.gitignore`).
- Don't paste auth keys, login URLs, your tailnet name or Tailscale IPs into the repo or logs.
- `tailscaled` runs with `sudo`. Keep in mind that other agents on the shared computer can use this node's routes too.
- Check Tailscale's security information before moving to a newer version.

## License

[MIT](LICENSE)
