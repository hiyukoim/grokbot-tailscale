<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · Français · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Une configuration minimale pour éviter que **Tailscale disparaisse à chaque mise à jour du système** sur l'ordinateur Linux partagé de Grok Bot. Elle n'utilise ni paquets apt root ni systemd. Les binaires statiques officiels et l'état (state) du nœud Tailscale sont placés sous `$HOME` (`/home/box`), qui est persistant. Même si le disque système est remplacé, vous retrouvez donc le même nœud avec **une seule commande et sans nouvelle authentification**.

L'approche s'inspire de [dots-tailscale](https://github.com/abruption/dots-tailscale), mais ce projet n'a pas besoin de shim de communication. Il rend Tailscale persistant et, si vous l'activez, vous permet de vous connecter à l'ordinateur en SSH depuis vos propres appareils. Il s'agit d'un projet personnel, pas d'un outil officiel de Tailscale.

**Version utilisée :** Tailscale `1.106.6` (modifiable avec `TAILSCALE_VERSION`). `install.sh` vérifie l'archive à l'aide du `.sha256` publié sur `pkgs.tailscale.com`. Si le `.sha256` ne peut pas être récupéré, le script affiche un avertissement et continue sans vérification. De plus, une somme de contrôle correcte ne prouve pas à elle seule qui a publié le fichier.

**Testé avec :** l'abonnement Grok Bot à 30 dollars par mois, dans le cadre de ce projet. La partie SSH, facultative, n'a été testée pour l'instant que dans des conteneurs Linux, pas sur Grok Bot.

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
| Ne touche pas au DNS | Le premier `up` utilise `--accept-dns=false` |
| SSH (facultatif) | `~/bin/tailscale-ssh on` active le SSH intégré à Tailscale. Désactivé par défaut, sans fichier de clé ni mot de passe |

## Emplacements

| Chemin | Rôle |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Binaires officiels |
| `~/.local/share/tailscale/` | State du nœud et clés d'hôte SSH (**secret**) |
| `~/bin/start-tailscale` | Script de démarrage et de reprise |
| `~/bin/tailscale-ssh` | Active ou désactive SSH et affiche son état |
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
~/bin/start-tailscale
```

Le state est toujours là, il n'est donc pas nécessaire de s'authentifier à nouveau. Relancez `up` uniquement si la clé du nœud a expiré ou a été supprimée. Si SSH est activé, ajoutez `--ssh` à cette commande `up`. Rien ne démarre automatiquement : quelqu'un doit exécuter cette commande après la mise à jour du système.

## SSH depuis vos propres appareils (facultatif)

```bash
~/bin/tailscale-ssh on      # aussi : off, status
```

Cette commande active le serveur SSH intégré à Tailscale, qui reste désactivé tant que vous ne l'exécutez pas. Ensuite, depuis l'un de vos appareils du même tailnet, utilisez le nom de machine affiché dans Tailscale :

```bash
ssh box@nom-machine
```

- **Aucune clé à copier.** Tailscale vérifie votre identité. Avec [sa politique par défaut](https://tailscale.com/kb/1193/tailscale-ssh), seuls vos propres appareils peuvent entrer, et une confirmation dans le navigateur vous est demandée de temps en temps. Si votre politique n'autorise personne, `~/bin/tailscale-ssh status` affiche un avertissement.
- **Vérifiez la clé d'hôte.** À la première connexion, comparez l'empreinte affichée par `ssh` avec celle de `~/bin/tailscale-ssh status`.
- **SSH survit aux mises à jour du système.** Le réglage et les clés d'hôte se trouvent dans votre dossier personnel, donc `~/bin/start-tailscale` rétablit aussi SSH. Le paquet apt `openssh-server` devrait être réinstallé à chaque fois.
- **Uniquement dans le tailnet.** Tant que SSH est activé, Tailscale répond sur le port 22 de l'adresse Tailscale et n'ouvre rien sur les autres interfaces. Si `openssh-server` est aussi installé, c'est sa clé d'hôte qui est utilisée, et elle change après une mise à jour du système.

## Sécurité et confidentialité

- `tailscaled.state` contient la clé privée du nœud. **Ne le commitez et ne le partagez jamais** (il figure déjà dans `.gitignore`).
- Ne collez pas de clés d'authentification, d'URL de connexion, le nom de votre tailnet ni d'adresses IP Tailscale dans le dépôt ou les journaux.
- `tailscaled` s'exécute avec `sudo`. Gardez à l'esprit que d'autres agents sur l'ordinateur partagé peuvent aussi utiliser les routes de ce nœud.
- Toute personne qui entre en SSH a accès à tous les fichiers et sessions de cet ordinateur, ainsi qu'à `sudo`. La politique par défaut de Tailscale autorise aussi la connexion en tant que `root`. Pour n'autoriser que `box`, indiquez `"users": ["box"]` dans la règle SSH de la politique de votre tailnet.
- Consultez les informations de sécurité de Tailscale avant de passer à une version plus récente.

## Licence

[MIT](LICENSE)
