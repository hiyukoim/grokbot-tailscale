<h1 align="center">grokbot-tailscale</h1>

<p align="center">日本語 · English summary below</p>

Grok Bot の共有 Linux コンピュータで、**OS 更新のたびに Tailscale が消える問題**を防ぐための最小構成です。root の apt パッケージや systemd を使わず、公式の静的バイナリと Tailscale ノード状態（state）を永続領域 `$HOME`（`/home/box`）配下に置くので、OS ディスクが差し替えられても **コマンド 1 回・再認証なし** で同じノードとして復帰できます。

[dots-tailscale](https://github.com/abruption/dots-tailscale) の考え方を参考にしていますが、SSH サーバーや通信シムは含まず Tailscale の永続化だけに絞っています。Tailscale 公式ツールではない個人用プロジェクトです。

**対象バージョン:** Tailscale `1.106.6`（`TAILSCALE_VERSION` で変更可）。`install.sh` は `pkgs.tailscale.com` 公開の `.sha256` でアーカイブを検証しますが、チェックサム一致だけでは配布元の真正性は保証されません。

## なぜ消えるのか

| 領域 | OS 更新時 | 中身の例 |
|---|---|---|
| `/`（`/usr`, `/var`, `/etc`） | **新しいベースイメージに丸ごと差し替え** | apt で入れた `tailscale`、`/var/lib/tailscale`、apt の hold 設定、systemd ユニット |
| `/home/box`, `/workspace` | **そのまま残る** | このリポで入れるバイナリと state |

apt の hold や公式 apt リポジトリでは防げません（パッケージ DB ごと差し替わるため）。

## 機能

| 機能 | 内容 |
|---|---|
| ホーム配下インストール | `tailscale` / `tailscaled` を `~/.local/bin` へ（amd64 / arm64 自動判別） |
| state 永続化 | `--state` / `--statedir` を `~/.local/share/tailscale`（`700`、state ファイルは `600`）に固定 |
| 冪等な起動 | `tailscaled` 起動済みなら状態表示のみで終了 |
| TUN → userspace フォールバック | TUN で起動できない環境では `--tun=userspace-networking` で再起動 |
| DNS を奪わない | 初回 `up` は `--accept-dns=false` |

## 配置

| パス | 役割 |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | 公式バイナリ |
| `~/.local/share/tailscale/` | ノード state（**秘密情報**） |
| `~/bin/start-tailscale` | 起動・復帰ヘルパー |
| `/var/run/tailscale/tailscaled.sock` | ソケット（OS 側、毎回再作成） |
| `/tmp/tailscaled.log` | ログ |

## 初回インストールと認証

```bash
git clone <this repo> && cd grokbot-tailscale
./install.sh                      # TAILSCALE_VERSION=1.106.6 ./install.sh でも可
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# 表示されたログイン URL を開いてこのマシンを承認
```

## OS 更新後の復帰（1 コマンド）

```bash
~/bin/start-tailscale
```

state が残っているので再認証は不要です。ノードキーが失効・削除されていた場合のみ `up` をやり直してください。自動起動はしません（OS 更新後に誰かがこのコマンドを実行する必要があります）。

## セキュリティ / プライバシー

- `tailscaled.state` はノードの秘密鍵を含みます。**絶対にコミット・共有しない**でください（`.gitignore` 済み）。
- 認証キー、ログイン URL、tailnet 名、Tailscale IP をリポやログに貼らないでください。
- `tailscaled` は `sudo` で動きます。共有コンピュータ上の他エージェントもこのノードの経路を使える点に注意してください。
- バージョンを上げる前に Tailscale のセキュリティ情報を確認してください。

---

## English summary

Keeps Tailscale working on Grok Bot's shared computer, where the OS disk (`/`) is replaced on updates but `/home/box` and `/workspace` persist. `install.sh` puts the official static `tailscale`/`tailscaled` (default 1.106.6, amd64/arm64, sha256-checked) in `~/.local/bin`, creates `~/.local/share/tailscale` (mode 700) for node state, and installs `~/bin/start-tailscale`. After any OS update, run `~/bin/start-tailscale` to rejoin as the same node without re-authenticating. It is idempotent and falls back to userspace networking if TUN fails. Never commit `tailscaled.state` or auth keys. MIT licensed; not affiliated with Tailscale.
