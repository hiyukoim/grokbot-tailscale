<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · Türkçe</p>

Grok Bot'un paylaşılan Linux bilgisayarında **Tailscale'in her işletim sistemi güncellemesinde kaybolmasını** önleyen minimal bir kurulum. Root apt paketleri veya systemd kullanmaz. Resmi statik ikili dosyalar ve Tailscale düğüm durumu (state), kalıcı olan `$HOME` (`/home/box`) altında tutulur. Böylece işletim sistemi diski değiştirilse bile **tek komutla ve yeniden kimlik doğrulaması yapmadan** aynı düğüm olarak geri dönebilirsiniz.

Yaklaşım [dots-tailscale](https://github.com/abruption/dots-tailscale) projesinden esinlenmiştir. Ancak bu proje SSH sunucusu veya iletişim shim'i içermez, yalnızca Tailscale'in kalıcı olmasına odaklanır. Resmi bir Tailscale aracı değil, kişisel bir projedir.

**Kullanılan sürüm:** Tailscale `1.106.6` (`TAILSCALE_VERSION` ile değiştirilebilir). `install.sh`, arşivi `pkgs.tailscale.com` üzerinde yayımlanan `.sha256` ile doğrular. `.sha256` alınamazsa uyarı verir ve doğrulama yapmadan devam eder. Ayrıca sağlama toplamının eşleşmesi, dosyayı kimin yayımladığını tek başına kanıtlamaz.

**Test edildiği ortam:** Grok Bot'un aylık 30 dolarlık planı, projenin geliştiricisi tarafından.

## Neden kayboluyor

| Alan | İşletim sistemi güncellenince | Örnek içerik |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Tamamen yeni bir temel imajla değiştirilir** | apt ile kurulan `tailscale`, `/var/lib/tailscale`, apt hold ayarları, systemd birimleri |
| `/home/box`, `/workspace` | **Olduğu gibi kalır** | Bu deponun kurduğu ikili dosyalar ve state |

apt hold veya resmi apt deposu bunu önleyemez, çünkü paket veritabanının tamamı da değiştirilir.

## Özellikler

| Özellik | Açıklama |
|---|---|
| Ev dizinine kurulum | `tailscale` / `tailscaled` dosyalarını `~/.local/bin` içine koyar (amd64 / arm64 otomatik algılanır) |
| Kalıcı state | `--state` / `--statedir` değerlerini `~/.local/share/tailscale` olarak sabitler (`700`, state dosyası `600`) |
| Idempotent başlatma | `tailscaled` zaten çalışıyorsa yalnızca çalışan süreci gösterir ve çıkar |
| TUN → userspace geçişi | TUN ile başlatılamayan ortamlarda `--tun=userspace-networking` ile yeniden başlatır |
| Gözetleyici | `tailscale-keepalive` 20 saniyede bir kontrol eder, `tailscaled` durursa yeniden başlatır ve bellek yetersizken çekirdeğin onu sonlandırma olasılığını azaltır |
| DNS'e dokunmaz | İlk `up` komutu `--accept-dns=false` kullanır |

## Dosya konumları

| Yol | Görevi |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Resmi ikili dosyalar |
| `~/.local/share/tailscale/` | Düğüm state'i (**gizli**) |
| `~/bin/start-tailscale` | Başlatma ve geri dönüş betiği |
| `~/bin/tailscale-keepalive` | Gözetleyici |
| `~/bin/npm-sh` | Gözetleyiciyi de başlatan isteğe bağlı npm kabuğu |
| `/var/run/tailscale/tailscaled.sock` | Soket (işletim sistemi tarafında, her seferinde yeniden oluşturulur) |
| `/tmp/tailscaled.log` | Günlük |

## İlk kurulum ve kimlik doğrulama

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # veya: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Gösterilen giriş URL'sini açın ve bu makineyi onaylayın
```

## İşletim sistemi güncellemesinden sonra (tek komut)

```bash
~/bin/tailscale-keepalive
```

State yerinde durduğu için yeniden kimlik doğrulamanız gerekmez. `up` komutunu yalnızca düğüm anahtarının süresi dolduysa veya silindiyse yeniden çalıştırın. Tailscale kullanılabilir olduğunda `tailscale: Running` yazar ve istediğiniz zaman güvenle çalıştırılabilir.

## Otomatik başlatma

Bilgisayarda systemd ya da kullanıcılar için bir açılış kancası yok. `./install.sh --autostart`, `~/.npmrc` dosyasına `script-shell=~/bin/npm-sh` satırını (tam yol olarak) ekler. Bir bot uyandığında npm tabanlı bağlayıcıları başlar ve gözetleyiciyi de başlatır. Böyle bir bağlayıcısı olan bir bot uyanana kadar Tailscale kapalı kalır. Bu ayar tüm `npm` / `npx` komutları için geçerlidir; geri almak için o satırı silin.

## Güvenlik ve gizlilik

- `tailscaled.state` düğümün özel anahtarını içerir. **Asla commit etmeyin veya paylaşmayın** (`.gitignore` içinde zaten yer alır).
- Kimlik doğrulama anahtarlarını, giriş URL'lerini, tailnet adınızı veya Tailscale IP'lerini depoya ya da günlüklere yapıştırmayın.
- `tailscaled`, `sudo` ile çalışır. Paylaşılan bilgisayardaki diğer ajanların da bu düğümün rotalarını kullanabileceğini unutmayın.
- Daha yeni bir sürüme geçmeden önce Tailscale'in güvenlik bilgilerini kontrol edin.

## Lisans

[MIT](../../LICENSE)
