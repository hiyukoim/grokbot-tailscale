<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · Français · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Une configuration minimale pour éviter que **Tailscale disparaisse à chaque mise à jour du système** sur l'ordinateur Linux partagé de Grok Bot. Elle n'utilise ni paquets apt root ni systemd. Les binaires statiques officiels et l'état (state) du nœud Tailscale sont placés sous `$HOME` (`/home/box`), qui est persistant. Même si le disque système est remplacé, vous retrouvez donc le même nœud avec **une seule commande et sans nouvelle authentification**.

L'approche s'inspire de [dots-tailscale](https://github.com/abruption/dots-tailscale), mais ce projet n'inclut ni serveur SSH ni shim de communication et se limite à rendre Tailscale persistant. Il s'agit d'un projet personnel, pas d'un outil officiel de Tailscale.

**Version utilisée :** Tailscale `1.106.6` (modifiable avec `TAILSCALE_VERSION`). `install.sh` vérifie l'archive à l'aide du `.sha256` publié sur `pkgs.tailscale.com`. Si le `.sha256` ne peut pas être récupéré, le script affiche un avertissement et continue sans vérification. De plus, une somme de contrôle correcte ne prouve pas à elle seule qui a publié le fichier.

**Testé avec :** l'abonnement Grok Bot à 30 dollars par mois, dans le cadre de ce projet.

## Pourquoi Tailscale disparaît

| Zone | Lors d'une mise à jour du système | Exemples de contenu |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Entièrement remplacée par une nouvelle image de base** | `tailscale` installé avec apt, `/var/lib/tailscale`, réglages hold d'apt, unités systemd |
| `/home/box`, `/workspace` | **Conservées telles quelles** | Les binaires et le state installés par ce dépôt |

Ni un hold apt ni le dépôt apt officiel ne permettent de l'éviter, car toute la base de données des paquets est remplacée elle aussi.

## Fonctionnalités

| Fonctionnalité | Description |
|---|---|
| Installation dans le dossier personnel | Place `tailscale` / `tailscaled` dans `~/.local/bin` (détecte amd64 / arm64) |
| State persistant | Fixe `--state` / `--statedir` sur `~/.local/share/tailscale` (`700`, fichier de state en `600`) |
| Démarrage idempotent | Si `tailscaled` tourne déjà, affiche seulement le processus en cours et se termine |
| Repli TUN → userspace | Si le démarrage avec TUN est impossible, relance avec `--tun=userspace-networking` |
| Surveillance | `tailscale-keepalive` vérifie toutes les 20 s, relance `tailscaled` s'il s'arrête et réduit le risque que le noyau le tue quand la mémoire manque |
| Ne touche pas au DNS | Le premier `up` utilise `--accept-dns=false` |

## Emplacements

| Chemin | Rôle |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Binaires officiels |
| `~/.local/share/tailscale/` | State du nœud (**secret**) |
| `~/bin/start-tailscale` | Script de démarrage et de reprise |
| `~/bin/tailscale-keepalive` | Surveillance |
| `~/bin/npm-sh` | Shell npm facultatif qui lance aussi la surveillance |
| `/var/run/tailscale/tailscaled.sock` | Socket (côté système, recréé à chaque fois) |
| `/tmp/tailscaled.log` | Journal |

## Première installation et authentification

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # ou : TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Ouvrez l'URL de connexion affichée et approuvez cette machine
```

## Après une mise à jour du système (une commande)

```bash
~/bin/tailscale-keepalive
```

L'état est toujours là, il n'est donc pas nécessaire de s'authentifier à nouveau. Ne relancez `up` que si la clé du nœud a expiré ou a été supprimée. La commande affiche `tailscale: Running` dès que Tailscale est utilisable, et peut être lancée à tout moment sans risque.

## Démarrage automatique

L'ordinateur n'a ni systemd ni mécanisme de démarrage accessible aux utilisateurs. Avec `./install.sh --autostart`, `script-shell=~/bin/npm-sh` (en chemin complet) est ajouté à `~/.npmrc`. Quand un bot se réveille, ses connecteurs npm démarrent et lancent aussi la surveillance. Tant qu'aucun bot doté d'un tel connecteur ne se réveille, Tailscale reste arrêté. Ce réglage s'applique à toutes les commandes `npm` / `npx` ; pour l'annuler, supprimez cette ligne.

## Sécurité et confidentialité

- `tailscaled.state` contient la clé privée du nœud. **Ne le commitez et ne le partagez jamais** (il figure déjà dans `.gitignore`).
- Ne collez pas de clés d'authentification, d'URL de connexion, le nom de votre tailnet ni d'adresses IP Tailscale dans le dépôt ou les journaux.
- `tailscaled` s'exécute avec `sudo`. Gardez à l'esprit que d'autres agents sur l'ordinateur partagé peuvent aussi utiliser les routes de ce nœud.
- Consultez les informations de sécurité de Tailscale avant de passer à une version plus récente.

## Licence

[MIT](../../LICENSE)
