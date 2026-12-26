<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · Deutsch · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Eine minimale Einrichtung, die verhindert, dass **Tailscale bei jedem Betriebssystem-Update verschwindet**, und zwar auf dem gemeinsam genutzten Linux-Rechner von Grok Bot. Sie kommt ohne apt-Pakete mit Root-Rechten und ohne systemd aus. Die offiziellen statischen Binärdateien und der Zustand (State) des Tailscale-Knotens liegen unter `$HOME` (`/home/box`), das erhalten bleibt. Auch wenn die Systemfestplatte ersetzt wird, bist du deshalb mit **einem einzigen Befehl und ohne erneute Anmeldung** wieder als derselbe Knoten verbunden.

Der Ansatz ist von [dots-tailscale](https://github.com/abruption/dots-tailscale) inspiriert. Dieses Projekt braucht aber keinen Kommunikations-Shim. Es erhält Tailscale dauerhaft und ermöglicht dir auf Wunsch, dich von deinen eigenen Geräten per SSH auf dem Rechner anzumelden. Es ist ein persönliches Projekt und kein offizielles Tailscale-Tool.

**Verwendete Version:** Tailscale `1.106.6` (mit `TAILSCALE_VERSION` änderbar). `install.sh` prüft das Archiv anhand der auf `pkgs.tailscale.com` veröffentlichten `.sha256`. Lässt sich die `.sha256` nicht abrufen, gibt das Skript eine Warnung aus und fährt ohne Prüfung fort. Eine übereinstimmende Prüfsumme allein beweist außerdem nicht, von wem die Datei stammt.

**Getestet mit:** dem Grok-Bot-Tarif für 30 US-Dollar pro Monat, im Rahmen dieses Projekts. Der optionale SSH-Teil wurde bisher nur in Linux-Containern getestet, noch nicht auf Grok Bot.

## Warum Tailscale verschwindet

| Bereich | Beim Betriebssystem-Update | Was dort liegt |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Wird komplett durch ein neues Basis-Image ersetzt** | per apt installiertes `tailscale`, `/var/lib/tailscale`, apt-Hold-Einstellungen, systemd-Units |
| `/home/box`, `/workspace` | **Bleibt unverändert** | Die Binärdateien und der State, die dieses Repo installiert |

Weder ein apt-Hold noch das offizielle apt-Repository verhindern das, weil auch die gesamte Paketdatenbank ersetzt wird.

## Funktionen

| Funktion | Beschreibung |
|---|---|
| Installation im Home-Verzeichnis | Legt `tailscale` / `tailscaled` in `~/.local/bin` ab (erkennt amd64 / arm64) |
| Dauerhafter State | Legt `--state` / `--statedir` auf `~/.local/share/tailscale` fest (`700`, State-Datei `600`) |
| Idempotenter Start | Läuft `tailscaled` bereits, wird nur der laufende Prozess angezeigt |
| Fallback TUN → userspace | Wo der Start mit TUN nicht möglich ist, folgt ein Neustart mit `--tun=userspace-networking` |
| Lässt DNS in Ruhe | Das erste `up` verwendet `--accept-dns=false` |
| SSH (optional) | `~/bin/tailscale-ssh on` schaltet das in Tailscale eingebaute SSH ein. Standardmäßig aus, ohne Schlüsseldateien und Passwörter |

## Speicherorte

| Pfad | Zweck |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Offizielle Binärdateien |
| `~/.local/share/tailscale/` | State des Knotens und SSH-Hostschlüssel (**geheim**) |
| `~/bin/start-tailscale` | Skript zum Starten und Wiederherstellen |
| `~/bin/tailscale-ssh` | Schaltet SSH ein oder aus und zeigt den Status |
| `/var/run/tailscale/tailscaled.sock` | Socket (auf der Systemseite, wird jedes Mal neu angelegt) |
| `/tmp/tailscaled.log` | Protokoll |

## Erste Installation und Anmeldung

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # oder: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Die angezeigte Anmelde-URL öffnen und diesen Rechner freigeben
```

## Nach einem Betriebssystem-Update (ein Befehl)

```bash
~/bin/start-tailscale
```

Der State ist noch vorhanden, eine erneute Anmeldung ist also nicht nötig. Führe `up` nur dann noch einmal aus, wenn der Knotenschlüssel abgelaufen ist oder gelöscht wurde. Wenn SSH eingeschaltet ist, ergänze bei diesem `up` die Option `--ssh`. Es startet nichts automatisch: Nach einem Betriebssystem-Update muss jemand diesen Befehl ausführen.

## SSH von deinen eigenen Geräten (optional)

```bash
~/bin/tailscale-ssh on      # außerdem: off, status
```

Das schaltet den in Tailscale eingebauten SSH-Server ein. Bis dahin bleibt er aus. Verbinde dich dann von einem deiner eigenen Geräte im selben Tailnet mit dem Rechnernamen, den Tailscale anzeigt:

```bash
ssh box@rechnername
```

- **Keine Schlüssel kopieren.** Tailscale prüft, wer du bist. Mit der [Standardrichtlinie](https://tailscale.com/kb/1193/tailscale-ssh) kommen nur deine eigenen Geräte hinein, und du musst die Anmeldung ab und zu im Browser bestätigen. Wenn deine Richtlinie niemanden zulässt, zeigt `~/bin/tailscale-ssh status` eine Warnung.
- **Hostschlüssel prüfen.** Vergleiche bei der ersten Verbindung den Fingerabdruck, den `ssh` anzeigt, mit dem aus `~/bin/tailscale-ssh status`.
- **Übersteht Betriebssystem-Updates.** Einstellung und Hostschlüssel liegen in deinem Home-Verzeichnis, daher bringt `~/bin/start-tailscale` auch SSH zurück. `openssh-server` aus apt müsste jedes Mal neu installiert werden.
- **Nur im Tailnet.** Solange SSH an ist, beantwortet Tailscale Port 22 auf der Tailscale-Adresse und öffnet nichts auf anderen Schnittstellen. Ist zusätzlich `openssh-server` installiert, wird dessen Hostschlüssel verwendet, und der ändert sich nach einem Betriebssystem-Update.

## Sicherheit und Datenschutz

- `tailscaled.state` enthält den privaten Schlüssel des Knotens. **Niemals committen oder weitergeben** (steht bereits in `.gitignore`).
- Füge keine Auth-Keys, Anmelde-URLs, Tailnet-Namen oder Tailscale-IPs in das Repo oder in Protokolle ein.
- `tailscaled` läuft mit `sudo`. Bedenke, dass auch andere Agenten auf dem gemeinsam genutzten Rechner die Routen dieses Knotens nutzen können.
- Wer per SSH hineinkommt, hat Zugriff auf alle Dateien und Anmeldungen dieses Rechners und auf `sudo`. Die Standardrichtlinie von Tailscale erlaubt auch die Anmeldung als `root`. Um nur `box` zuzulassen, setze `"users": ["box"]` in der SSH-Regel deiner Tailnet-Richtlinie.
- Prüfe die Sicherheitshinweise von Tailscale, bevor du auf eine neuere Version wechselst.

## Lizenz

[MIT](LICENSE)
