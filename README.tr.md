<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · Türkçe</p>

Grok Bot'un paylaşılan Linux bilgisayarında **Tailscale'in her işletim sistemi güncellemesinde kaybolmasını** önleyen minimal bir kurulum. Root apt paketleri veya systemd kullanmaz. Resmi statik ikili dosyalar ve Tailscale düğüm durumu (state), kalıcı olan `$HOME` (`/home/box`) altında tutulur. Böylece işletim sistemi diski değiştirilse bile **tek komutla ve yeniden kimlik doğrulaması yapmadan** aynı düğüm olarak geri dönebilirsiniz.

Yaklaşım [dots-tailscale](https://github.com/abruption/dots-tailscale) projesinden esinlenmiştir. Ancak bu proje iletişim shim'i gerektirmez. Tailscale'i kalıcı kılar ve isterseniz kendi cihazlarınızdan bu bilgisayara SSH ile bağlanmanızı sağlar. Resmi bir Tailscale aracı değil, kişisel bir projedir.

**Kullanılan sürüm:** Tailscale `1.106.6` (`TAILSCALE_VERSION` ile değiştirilebilir). `install.sh`, arşivi `pkgs.tailscale.com` üzerinde yayımlanan `.sha256` ile doğrular. `.sha256` alınamazsa uyarı verir ve doğrulama yapmadan devam eder. Ayrıca sağlama toplamının eşleşmesi, dosyayı kimin yayımladığını tek başına kanıtlamaz.

**Test edildiği ortam:** Grok Bot'un aylık 30 dolarlık planı, projenin geliştiricisi tarafından. İsteğe bağlı SSH bölümü şimdiye kadar yalnızca Linux konteynerlerinde test edildi, Grok Bot üzerinde henüz test edilmedi.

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
| DNS'e dokunmaz | İlk `up` komutu `--accept-dns=false` kullanır |
| SSH (isteğe bağlı) | `~/bin/tailscale-ssh on`, Tailscale'in yerleşik SSH özelliğini açar. Varsayılan olarak kapalıdır, anahtar dosyası veya parola gerekmez |

## Dosya konumları

| Yol | Görevi |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Resmi ikili dosyalar |
| `~/.local/share/tailscale/` | Düğüm state'i ve SSH ana makine anahtarları (**gizli**) |
| `~/bin/start-tailscale` | Başlatma ve geri dönüş betiği |
| `~/bin/tailscale-ssh` | SSH'yi açar, kapatır ve durumunu gösterir |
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
~/bin/start-tailscale
```

State korunduğu için yeniden kimlik doğrulaması gerekmez. `up` komutunu yalnızca düğüm anahtarının süresi dolduysa veya anahtar silindiyse yeniden çalıştırın. SSH açıksa bu `up` komutuna `--ssh` ekleyin. Hiçbir şey otomatik başlamaz: işletim sistemi güncellemesinden sonra birinin bu komutu çalıştırması gerekir.

## Kendi cihazlarınızdan SSH (isteğe bağlı)

```bash
~/bin/tailscale-ssh on      # ayrıca: off, status
```

Bu komut Tailscale'in yerleşik SSH sunucusunu açar. Komutu çalıştırana kadar sunucu kapalı kalır. Ardından aynı tailnet'teki kendi cihazlarınızdan birinde, Tailscale'de görünen makine adını kullanın:

```bash
ssh box@makine-adı
```

- **Kopyalanacak anahtar yok.** Kim olduğunuzu Tailscale doğrular. [Varsayılan politikada](https://tailscale.com/kb/1193/tailscale-ssh) yalnızca kendi cihazlarınız girebilir ve zaman zaman tarayıcıda onay istenir. Politikanız kimseye izin vermiyorsa `~/bin/tailscale-ssh status` bir uyarı gösterir.
- **Ana makine anahtarını kontrol edin.** İlk bağlantıda `ssh` komutunun gösterdiği parmak izini `~/bin/tailscale-ssh status` çıktısındakiyle karşılaştırın.
- **İşletim sistemi güncellemelerinden sonra da kalır.** Ayar ve ana makine anahtarları ev klasörünüzdedir, bu yüzden `~/bin/start-tailscale` SSH'yi de geri getirir. apt ile kurulan `openssh-server` ise her seferinde yeniden kurulmalıdır.
- **Yalnızca tailnet içinde.** SSH açıkken Tailscale adresindeki 22 numaralı bağlantı noktasını Tailscale yanıtlar ve diğer arayüzlerde hiçbir şey açmaz. `openssh-server` da kuruluysa onun ana makine anahtarı kullanılır ve bu anahtar işletim sistemi güncellemesinden sonra değişir.

## Güvenlik ve gizlilik

- `tailscaled.state` düğümün özel anahtarını içerir. **Asla commit etmeyin veya paylaşmayın** (`.gitignore` içinde zaten yer alır).
- Kimlik doğrulama anahtarlarını, giriş URL'lerini, tailnet adınızı veya Tailscale IP'lerini depoya ya da günlüklere yapıştırmayın.
- `tailscaled`, `sudo` ile çalışır. Paylaşılan bilgisayardaki diğer ajanların da bu düğümün rotalarını kullanabileceğini unutmayın.
- SSH ile giren kişi bu bilgisayardaki tüm dosyalara, oturumlara ve `sudo` yetkisine erişir. Tailscale'in varsayılan politikası `root` olarak girişe de izin verir. Yalnızca `box` kullanıcısına izin vermek için tailnet politikanızdaki SSH kuralında `"users": ["box"]` ayarlayın.
- Daha yeni bir sürüme geçmeden önce Tailscale'in güvenlik bilgilerini kontrol edin.

## Lisans

[MIT](LICENSE)
