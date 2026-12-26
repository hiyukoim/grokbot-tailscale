<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · 日本語 · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Grok Bot の共有 Linux コンピュータで、**OS 更新のたびに Tailscale が消える問題**を防ぐための最小構成です。root の apt パッケージや systemd を使わず、公式の静的バイナリと Tailscale ノード状態（state）を永続領域 `$HOME`（`/home/box`）配下に置くので、OS ディスクが差し替えられても **コマンド 1 回・再認証なし** で同じノードとして復帰できます。

[dots-tailscale](https://github.com/abruption/dots-tailscale) の考え方を参考にしていますが、通信シムは使いません。Tailscale を永続化し、有効にすれば自分の端末からこのコンピュータに SSH で入れます。Tailscale 公式ツールではない個人用プロジェクトです。

**対象バージョン:** Tailscale `1.106.6`（`TAILSCALE_VERSION` で変更可）。`install.sh` は `pkgs.tailscale.com` 公開の `.sha256` でアーカイブを検証します。`.sha256` を取得できなかった場合は、警告を出して検証なしで続行します。また、チェックサム一致だけでは配布元の真正性は保証されません。

**動作確認:** Grok Bot の月額 30 ドルのプランで、作者が動作を確認しています。任意機能の SSH は、今のところ Linux コンテナでのみテスト済みで、Grok Bot 上では未テストです。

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
| SSH（任意） | `~/bin/tailscale-ssh on` で Tailscale 内蔵の SSH を有効化。初期状態はオフ、鍵ファイルもパスワードも不要 |

## 配置

| パス | 役割 |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | 公式バイナリ |
| `~/.local/share/tailscale/` | ノード state と SSH ホスト鍵（**秘密情報**） |
| `~/bin/start-tailscale` | 起動・復帰ヘルパー |
| `~/bin/tailscale-ssh` | SSH のオン・オフと状態表示 |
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
~/bin/start-tailscale
```

state が残っているので再認証は不要です。ノードキーが失効・削除されていた場合のみ `up` をやり直してください。SSH をオンにしている場合は、その `up` に `--ssh` を付けてください。自動起動はしません（OS 更新後に誰かがこのコマンドを実行する必要があります）。

## 自分の端末から SSH で入る（任意）

```bash
~/bin/tailscale-ssh on      # ほかに off、status
```

Tailscale 内蔵の SSH サーバーを有効にします。このコマンドを実行するまではオフのままです。その後、同じ tailnet にある自分の端末から、Tailscale に表示されるマシン名を使って接続します。

```bash
ssh box@マシン名
```

- **鍵のコピーは不要です。** 本人確認は Tailscale が行います。[既定のポリシー](https://tailscale.com/kb/1193/tailscale-ssh)では自分の端末だけが入れ、ときどきブラウザでの確認を求められます。ポリシーで誰も許可されていない場合は、`~/bin/tailscale-ssh status` に警告が出ます。
- **ホスト鍵を確認してください。** 初回接続時に `ssh` が表示するフィンガープリントを、`~/bin/tailscale-ssh status` の表示と見比べます。
- **OS 更新後も残ります。** 設定とホスト鍵はホームフォルダーにあるため、`~/bin/start-tailscale` だけで SSH も復帰します。apt の `openssh-server` だと毎回入れ直しが必要です。
- **tailnet 内だけです。** SSH がオンの間は、Tailscale アドレスの 22 番ポートに Tailscale が応答し、ほかのインターフェースには何も開きません。`openssh-server` も入っている場合はそのホスト鍵が使われ、OS 更新後に変わります。

## セキュリティ / プライバシー

- `tailscaled.state` はノードの秘密鍵を含みます。**絶対にコミット・共有しない**でください（`.gitignore` 済み）。
- 認証キー、ログイン URL、tailnet 名、Tailscale IP をリポやログに貼らないでください。
- `tailscaled` は `sudo` で動きます。共有コンピュータ上の他エージェントもこのノードの経路を使える点に注意してください。
- SSH で入れる人は、このコンピュータのファイルとログイン情報のすべてに加え、`sudo` も使えます。Tailscale の既定ポリシーでは `root` でのログインも許可されます。`box` だけに限定するには、tailnet ポリシーの SSH ルールで `"users": ["box"]` を指定してください。
- バージョンを上げる前に Tailscale のセキュリティ情報を確認してください。

## ライセンス

[MIT](LICENSE)
