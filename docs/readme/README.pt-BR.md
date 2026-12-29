<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · Português (Brasil) · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Uma configuração mínima que evita que **o Tailscale desapareça a cada atualização do sistema operacional** no computador Linux compartilhado do Grok Bot. Ela não usa pacotes apt de root nem systemd. Os binários estáticos oficiais e o estado (state) do nó do Tailscale ficam em `$HOME` (`/home/box`), que é persistente. Assim, mesmo que o disco do sistema seja substituído, você volta como o mesmo nó com **um único comando e sem nova autenticação**.

A abordagem foi inspirada no [dots-tailscale](https://github.com/abruption/dots-tailscale), mas este projeto não inclui servidor SSH nem shim de comunicação e se limita a manter o Tailscale persistente. É um projeto pessoal, não uma ferramenta oficial do Tailscale.

**Versão usada:** Tailscale `1.106.6` (pode ser alterada com `TAILSCALE_VERSION`). O `install.sh` verifica o arquivo com o `.sha256` publicado em `pkgs.tailscale.com`. Se não conseguir baixar o `.sha256`, ele mostra um aviso e continua sem a verificação. Além disso, um checksum correto, por si só, não comprova quem publicou o arquivo.

**Testado em:** plano do Grok Bot de 30 dólares por mês, no âmbito deste projeto.

## Por que ele desaparece

| Área | Na atualização do sistema | O que fica ali |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Substituída por completo por uma nova imagem base** | `tailscale` instalado com apt, `/var/lib/tailscale`, configurações de hold do apt, units do systemd |
| `/home/box`, `/workspace` | **Mantidas como estão** | Os binários e o state instalados por este repositório |

Usar hold no apt ou o repositório apt oficial não resolve, porque todo o banco de dados de pacotes também é substituído.

## Recursos

| Recurso | O que faz |
|---|---|
| Instalação na pasta do usuário | Coloca `tailscale` / `tailscaled` em `~/.local/bin` (detecta amd64 / arm64) |
| State persistente | Fixa `--state` / `--statedir` em `~/.local/share/tailscale` (`700`, arquivo de state `600`) |
| Inicialização idempotente | Se o `tailscaled` já estiver rodando, apenas mostra o processo em execução e termina |
| Fallback de TUN → userspace | Onde não é possível iniciar com TUN, reinicia com `--tun=userspace-networking` |
| Monitoramento | O `tailscale-keepalive` verifica a cada 20 s, reinicia o `tailscaled` se ele cair e reduz a chance de o kernel encerrá-lo quando falta memória |
| Não assume o DNS | O primeiro `up` usa `--accept-dns=false` |

## Onde fica cada coisa

| Caminho | Função |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Binários oficiais |
| `~/.local/share/tailscale/` | State do nó (**secreto**) |
| `~/bin/start-tailscale` | Script de inicialização e recuperação |
| `~/bin/tailscale-keepalive` | Monitoramento |
| `~/bin/npm-sh` | Shell opcional do npm que também inicia o monitoramento |
| `/var/run/tailscale/tailscaled.sock` | Socket (no disco do sistema, recriado a cada vez) |
| `/tmp/tailscaled.log` | Log |

## Primeira instalação e autenticação

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # ou: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Abra a URL de login exibida e aprove esta máquina
```

## Depois de uma atualização do sistema (um comando)

```bash
~/bin/tailscale-keepalive
```

O estado continua lá, então não é preciso autenticar de novo. Só execute `up` novamente se a chave do nó tiver expirado ou sido excluída. O comando mostra `tailscale: Running` quando o Tailscale está pronto para uso e pode ser executado a qualquer momento.

## Início automático

O computador não tem systemd nem um gancho de inicialização para usuários. Com `./install.sh --autostart`, `script-shell=~/bin/npm-sh` (com o caminho completo) é adicionado ao `~/.npmrc`. Quando um bot acorda, seus conectores baseados em npm iniciam e também iniciam o monitoramento. Até que um bot com um conector desses acorde, o Tailscale fica desligado. Isso vale para todos os comandos `npm` / `npx`; para desfazer, apague essa linha.

## Segurança e privacidade

- O `tailscaled.state` contém a chave privada do nó. **Nunca faça commit nem compartilhe esse arquivo** (ele já está no `.gitignore`).
- Não cole chaves de autenticação, URLs de login, o nome da sua tailnet ou IPs do Tailscale no repositório nem em logs.
- O `tailscaled` roda com `sudo`. Lembre-se de que outros agentes no computador compartilhado também podem usar as rotas deste nó.
- Confira as informações de segurança do Tailscale antes de mudar para uma versão mais nova.

## Licença

[MIT](../../LICENSE)
