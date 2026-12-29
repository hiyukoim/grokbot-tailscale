<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · Bahasa Indonesia · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Konfigurasi minimal untuk mencegah **Tailscale hilang setiap kali OS diperbarui** di komputer Linux bersama milik Grok Bot. Konfigurasi ini tidak memakai paket apt root maupun systemd. Biner statis resmi dan state node Tailscale disimpan di bawah `$HOME` (`/home/box`) yang persisten. Jadi, meskipun disk OS diganti, Anda bisa kembali sebagai node yang sama dengan **satu perintah dan tanpa autentikasi ulang**.

Pendekatannya terinspirasi dari [dots-tailscale](https://github.com/abruption/dots-tailscale), tetapi proyek ini tidak menyertakan server SSH atau shim komunikasi dan hanya berfokus menjaga Tailscale tetap ada. Ini proyek pribadi, bukan alat resmi Tailscale.

**Versi yang digunakan:** Tailscale `1.106.6` (dapat diubah dengan `TAILSCALE_VERSION`). `install.sh` memeriksa arsip dengan `.sha256` yang dipublikasikan di `pkgs.tailscale.com`. Jika `.sha256` tidak dapat diunduh, skrip menampilkan peringatan dan melanjutkan tanpa pemeriksaan. Selain itu, checksum yang cocok saja tidak membuktikan siapa yang menerbitkan file tersebut.

**Diuji pada:** paket Grok Bot seharga 30 dolar AS per bulan, oleh pembuat proyek ini.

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
| Pemantau | `tailscale-keepalive` memeriksa setiap 20 detik, menjalankan ulang `tailscaled` jika berhenti, dan mengurangi kemungkinan kernel mematikannya saat memori habis |
| Tidak mengambil alih DNS | `up` pertama memakai `--accept-dns=false` |

## Lokasi file

| Path | Fungsi |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Biner resmi |
| `~/.local/share/tailscale/` | State node (**rahasia**) |
| `~/bin/start-tailscale` | Skrip untuk memulai dan memulihkan |
| `~/bin/tailscale-keepalive` | Pemantau |
| `~/bin/npm-sh` | Shell npm opsional yang juga memulai pemantau |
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
~/bin/tailscale-keepalive
```

State masih ada, jadi tidak perlu autentikasi ulang. Jalankan `up` lagi hanya jika kunci node sudah kedaluwarsa atau dihapus. Perintah ini menampilkan `tailscale: Running` setelah Tailscale bisa dipakai, dan aman dijalankan kapan saja.

## Mulai otomatis

Komputer ini tidak punya systemd maupun hook boot untuk pengguna. Dengan `./install.sh --autostart`, `script-shell=~/bin/npm-sh` (berupa path lengkap) ditambahkan ke `~/.npmrc`. Saat bot aktif, konektor berbasis npm miliknya dimulai dan ikut memulai pemantau. Sampai bot dengan konektor seperti itu aktif, Tailscale tetap mati. Pengaturan ini berlaku untuk semua perintah `npm` / `npx`; untuk membatalkannya, hapus baris tersebut.

## Keamanan dan privasi

- `tailscaled.state` berisi kunci privat node. **Jangan pernah meng-commit atau membagikannya** (sudah ada di `.gitignore`).
- Jangan menempelkan kunci autentikasi, URL login, nama tailnet, atau IP Tailscale ke repo maupun log.
- `tailscaled` berjalan dengan `sudo`. Ingat bahwa agen lain di komputer bersama juga dapat memakai rute node ini.
- Periksa informasi keamanan Tailscale sebelum beralih ke versi yang lebih baru.

## Lisensi

[MIT](../../LICENSE)
