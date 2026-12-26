<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center">English · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

A minimal setup that keeps **Tailscale from disappearing every time the OS is updated** on Grok Bot's shared Linux computer. It uses no root apt packages and no systemd. The official static binaries and the Tailscale node state live under `$HOME` (`/home/box`), which persists, so even after the OS disk is replaced you can come back as the same node with **one command and no re-authentication**.

It borrows its approach from [dots-tailscale](https://github.com/abruption/dots-tailscale), but needs no proxy shim. It keeps Tailscale persistent and, if you turn it on, lets you SSH into the computer from your own devices. This is a personal project, not an official Tailscale tool.

**Version covered:** Tailscale `1.106.6` (change it with `TAILSCALE_VERSION`). `install.sh` checks the archive against the `.sha256` published on `pkgs.tailscale.com`. If the `.sha256` can't be fetched, it prints a warning and continues without the check. A matching checksum alone does not prove who published the file.

**Tested on:** Grok Bot's $30/month plan, by the author. The optional SSH part has only been tested in Linux containers so far, not on Grok Bot.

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
| Leaves DNS alone | The first `up` uses `--accept-dns=false` |
| SSH (optional) | `~/bin/tailscale-ssh on` turns on Tailscale's built-in SSH. Off by default, no key files or passwords |

## Layout

| Path | Role |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Official binaries |
| `~/.local/share/tailscale/` | Node state and SSH host keys (**secret**) |
| `~/bin/start-tailscale` | Start and recovery helper |
| `~/bin/tailscale-ssh` | Turns SSH on or off and shows its status |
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
~/bin/start-tailscale
```

The state is still there, so you don't need to authenticate again. Run `up` again only if the node key has expired or been deleted. With SSH turned on, add `--ssh` to that `up`. Nothing starts automatically: someone has to run this command after an OS update.

## SSH from your own devices (optional)

```bash
~/bin/tailscale-ssh on      # also: off, status
```

This turns on Tailscale's built-in SSH server. It stays off until you run this. Then, on one of your own devices in the same tailnet, use the machine name shown in Tailscale:

```bash
ssh box@machine-name
```

- **No keys to copy.** Tailscale checks who you are. With [its default policy](https://tailscale.com/kb/1193/tailscale-ssh) only your own devices get in, and it asks you to confirm in the browser from time to time. If your policy allows nobody in, `~/bin/tailscale-ssh status` shows a warning.
- **Check the host key.** On the first connection, compare the fingerprint `ssh` shows with the one `~/bin/tailscale-ssh status` prints.
- **It survives OS updates.** The setting and the host keys live in your home folder, so `~/bin/start-tailscale` brings SSH back too. `openssh-server` from apt would have to be installed again every time.
- **Tailnet only.** While SSH is on, Tailscale answers port 22 on the Tailscale address and opens nothing on other interfaces. If `openssh-server` is installed as well, its host key is used, and that one changes after an OS update.

## Security and privacy

- `tailscaled.state` contains the node's private key. **Never commit or share it** (it is already in `.gitignore`).
- Don't paste auth keys, login URLs, your tailnet name or Tailscale IPs into the repo or logs.
- `tailscaled` runs with `sudo`. Keep in mind that other agents on the shared computer can use this node's routes too.
- Whoever gets in over SSH has all of this computer's files and logins, and `sudo`. Tailscale's default policy also allows login as `root`. To allow only `box`, set `"users": ["box"]` in the SSH rule of your tailnet policy.
- Check Tailscale's security information before moving to a newer version.

## License

[MIT](LICENSE)
