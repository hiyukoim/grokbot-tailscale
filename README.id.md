<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · Bahasa Indonesia · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Konfigurasi minimal untuk mencegah **Tailscale hilang setiap kali OS diperbarui** di komputer Linux bersama milik Grok Bot. Konfigurasi ini tidak memakai paket apt root maupun systemd. Biner statis resmi dan state node Tailscale disimpan di bawah `$HOME` (`/home/box`) yang persisten. Jadi, meskipun disk OS diganti, Anda bisa kembali sebagai node yang sama dengan **satu perintah dan tanpa autentikasi ulang**.

Pendekatannya terinspirasi dari [dots-tailscale](https://github.com/abruption/dots-tailscale), tetapi proyek ini tidak memerlukan shim komunikasi. Proyek ini menjaga Tailscale tetap ada dan, jika Anda mengaktifkannya, memungkinkan Anda masuk ke komputer lewat SSH dari perangkat Anda sendiri. Ini proyek pribadi, bukan alat resmi Tailscale.

**Versi yang digunakan:** Tailscale `1.106.6` (dapat diubah dengan `TAILSCALE_VERSION`). `install.sh` memeriksa arsip dengan `.sha256` yang dipublikasikan di `pkgs.tailscale.com`. Jika `.sha256` tidak dapat diunduh, skrip menampilkan peringatan dan melanjutkan tanpa pemeriksaan. Selain itu, checksum yang cocok saja tidak membuktikan siapa yang menerbitkan file tersebut.

**Diuji pada:** paket Grok Bot seharga 30 dolar AS per bulan, oleh pembuat proyek ini. Bagian SSH yang opsional sejauh ini baru diuji di kontainer Linux, belum di Grok Bot.

## Mengapa bisa hilang

| Area | Saat OS diperbarui | Contoh isinya |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Diganti seluruhnya dengan image dasar baru** | `tailscale` yang dipasang lewat apt, `/var/lib/tailscale`, pengaturan hold apt, unit systemd |
| `/home/box`, `/workspace` | **Tetap seperti semula** | Biner dan state yang dipasang oleh repo ini |

Hold apt atau repositori apt resmi tidak bisa mencegahnya, karena seluruh basis data paket juga ikut diganti.

## Fitur

| Fitur | Keterangan |
|---|---|
| Instalasi di direktori home | Menempatkan `tailscale` / `tailscaled` di `~/.local/bin` (mendeteksi amd64 / arm64) |
| State persisten | Menetapkan `--state` / `--statedir` ke `~/.local/share/tailscale` (`700`, file state `600`) |
| Start yang idempoten | Jika `tailscaled` sudah berjalan, hanya menampilkan proses yang berjalan lalu selesai |
| Fallback TUN → userspace | Jika tidak bisa dimulai dengan TUN, dijalankan ulang dengan `--tun=userspace-networking` |
| Tidak mengambil alih DNS | `up` pertama memakai `--accept-dns=false` |
| SSH (opsional) | `~/bin/tailscale-ssh on` mengaktifkan SSH bawaan Tailscale. Nonaktif secara default, tanpa file kunci atau kata sandi |

## Lokasi file

| Path | Fungsi |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Biner resmi |
| `~/.local/share/tailscale/` | State node dan kunci host SSH (**rahasia**) |
| `~/bin/start-tailscale` | Skrip untuk memulai dan memulihkan |
| `~/bin/tailscale-ssh` | Mengaktifkan atau menonaktifkan SSH dan menampilkan statusnya |
| `/var/run/tailscale/tailscaled.sock` | Socket (di sisi OS, dibuat ulang setiap kali) |
| `/tmp/tailscaled.log` | Log |

## Instalasi pertama dan autentikasi

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # atau: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Buka URL login yang ditampilkan dan setujui mesin ini
```

## Setelah OS diperbarui (satu perintah)

```bash
~/bin/start-tailscale
```

Karena state masih ada, Anda tidak perlu melakukan autentikasi ulang. Jalankan `up` lagi hanya jika kunci node sudah kedaluwarsa atau dihapus. Jika SSH aktif, tambahkan `--ssh` pada perintah `up` itu. Tidak ada yang dimulai secara otomatis: seseorang harus menjalankan perintah ini setelah OS diperbarui.

## SSH dari perangkat Anda sendiri (opsional)

```bash
~/bin/tailscale-ssh on      # juga: off, status
```

Perintah ini mengaktifkan server SSH bawaan Tailscale. Server ini tetap nonaktif sampai Anda menjalankannya. Setelah itu, dari salah satu perangkat Anda di tailnet yang sama, gunakan nama mesin yang tampil di Tailscale:

```bash
ssh box@nama-mesin
```

- **Tidak ada kunci yang perlu disalin.** Tailscale memeriksa identitas Anda. Dengan [kebijakan default-nya](https://tailscale.com/kb/1193/tailscale-ssh), hanya perangkat Anda sendiri yang bisa masuk, dan sesekali Anda diminta mengonfirmasi di browser. Jika kebijakan Anda tidak mengizinkan siapa pun, `~/bin/tailscale-ssh status` menampilkan peringatan.
- **Periksa kunci host.** Saat koneksi pertama, bandingkan sidik jari yang ditampilkan `ssh` dengan yang ada di `~/bin/tailscale-ssh status`.
- **Tetap ada setelah OS diperbarui.** Pengaturan dan kunci host tersimpan di folder home, jadi `~/bin/start-tailscale` juga memulihkan SSH. `openssh-server` dari apt harus dipasang ulang setiap kali.
- **Hanya di tailnet.** Selama SSH aktif, Tailscale menjawab port 22 di alamat Tailscale dan tidak membuka apa pun di antarmuka lain. Jika `openssh-server` juga terpasang, kunci host miliknya yang dipakai, dan kunci itu berubah setelah OS diperbarui.

## Keamanan dan privasi

- `tailscaled.state` berisi kunci privat node. **Jangan pernah meng-commit atau membagikannya** (sudah ada di `.gitignore`).
- Jangan menempelkan kunci autentikasi, URL login, nama tailnet, atau IP Tailscale ke repo maupun log.
- `tailscaled` berjalan dengan `sudo`. Ingat bahwa agen lain di komputer bersama juga dapat memakai rute node ini.
- Siapa pun yang masuk lewat SSH dapat mengakses semua file dan login di komputer ini, serta `sudo`. Kebijakan default Tailscale juga mengizinkan login sebagai `root`. Untuk hanya mengizinkan `box`, atur `"users": ["box"]` pada aturan SSH di kebijakan tailnet Anda.
- Periksa informasi keamanan Tailscale sebelum beralih ke versi yang lebih baru.

## Lisensi

[MIT](LICENSE)
