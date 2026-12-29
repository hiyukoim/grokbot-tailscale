<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · 日本語 · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Grok Bot の共有 Linux コンピュータで、**OS 更新のたびに Tailscale が消える問題**を防ぐための最小構成です。root の apt パッケージや systemd を使わず、公式の静的バイナリと Tailscale ノード状態（state）を永続領域 `$HOME`（`/home/box`）配下に置くので、OS ディスクが差し替えられても **コマンド 1 回・再認証なし** で同じノードとして復帰できます。

[dots-tailscale](https://github.com/abruption/dots-tailscale) の考え方を参考にしていますが、SSH サーバーや通信シムは含まず Tailscale の永続化だけに絞っています。Tailscale 公式ツールではない個人用プロジェクトです。

**対象バージョン:** Tailscale `1.106.6`（`TAILSCALE_VERSION` で変更可）。`install.sh` は `pkgs.tailscale.com` 公開の `.sha256` でアーカイブを検証します。`.sha256` を取得できなかった場合は、警告を出して検証なしで続行します。また、チェックサム一致だけでは配布元の真正性は保証されません。

**動作確認:** Grok Bot の月額 30 ドルのプランで、作者が動作を確認しています。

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
| 見張り | `tailscale-keepalive` が20秒ごとに確認し、`tailscaled` が落ちたら再起動。メモリ不足のときも強制終了されにくくする |
| DNS を奪わない | 初回 `up` は `--accept-dns=false` |

## 配置

| パス | 役割 |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | 公式バイナリ |
| `~/.local/share/tailscale/` | ノード state（**秘密情報**） |
| `~/bin/start-tailscale` | 起動・復帰ヘルパー |
| `~/bin/tailscale-keepalive` | 見張り |
| `~/bin/npm-sh` | 見張りも起動する npm 用シェル（任意） |
| `/var/run/tailscale/tailscaled.sock` | ソケット（OS 側、毎回再作成） |
| `/tmp/tailscaled.log` | ログ |

## 初回インストールと認証

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # TAILSCALE_VERSION=1.106.6 ./install.sh でも可
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# 表示されたログイン URL を開いてこのマシンを承認
```

## OS 更新後の復帰（1 コマンド）

```bash
~/bin/tailscale-keepalive
```

state が残っているので再認証は不要です。ノードキーが失効・削除されていた場合のみ `up` をやり直してください。Tailscale が使える状態になると `tailscale: Running` と表示します。いつ実行しても安全です。

## 自動起動

このコンピュータには systemd も、ユーザーが使える起動時フックもありません。`./install.sh --autostart` を使うと、`~/.npmrc` に `script-shell=~/bin/npm-sh`（実際はフルパス）を追加します。ボットが動き出すと npm ベースのコネクタが起動し、そのとき見張りも起動します。そうしたコネクタを持つボットが動き出すまでは、Tailscale は止まったままです。この設定はすべての `npm` / `npx` コマンドに効きます。元に戻すには、その行を削除してください。

## セキュリティ / プライバシー

- `tailscaled.state` はノードの秘密鍵を含みます。**絶対にコミット・共有しない**でください（`.gitignore` 済み）。
- 認証キー、ログイン URL、tailnet 名、Tailscale IP をリポやログに貼らないでください。
- `tailscaled` は `sudo` で動きます。共有コンピュータ上の他エージェントもこのノードの経路を使える点に注意してください。
- バージョンを上げる前に Tailscale のセキュリティ情報を確認してください。

## ライセンス

[MIT](../../LICENSE)
