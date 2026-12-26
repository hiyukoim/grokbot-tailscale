<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · Português (Brasil) · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Uma configuração mínima que evita que **o Tailscale desapareça a cada atualização do sistema operacional** no computador Linux compartilhado do Grok Bot. Ela não usa pacotes apt de root nem systemd. Os binários estáticos oficiais e o estado (state) do nó do Tailscale ficam em `$HOME` (`/home/box`), que é persistente. Assim, mesmo que o disco do sistema seja substituído, você volta como o mesmo nó com **um único comando e sem nova autenticação**.

A abordagem foi inspirada no [dots-tailscale](https://github.com/abruption/dots-tailscale), mas este projeto não precisa de shim de comunicação. Ele mantém o Tailscale persistente e, se você ativar, permite entrar no computador por SSH a partir dos seus próprios dispositivos. É um projeto pessoal, não uma ferramenta oficial do Tailscale.

**Versão usada:** Tailscale `1.106.6` (pode ser alterada com `TAILSCALE_VERSION`). O `install.sh` verifica o arquivo com o `.sha256` publicado em `pkgs.tailscale.com`. Se não conseguir baixar o `.sha256`, ele mostra um aviso e continua sem a verificação. Além disso, um checksum correto, por si só, não comprova quem publicou o arquivo.

**Testado em:** plano do Grok Bot de 30 dólares por mês, no âmbito deste projeto. A parte opcional de SSH só foi testada em contêineres Linux até agora, não no Grok Bot.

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
| Não assume o DNS | O primeiro `up` usa `--accept-dns=false` |
| SSH (opcional) | `~/bin/tailscale-ssh on` ativa o SSH embutido no Tailscale. Desativado por padrão, sem arquivos de chave nem senhas |

## Onde fica cada coisa

| Caminho | Função |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Binários oficiais |
| `~/.local/share/tailscale/` | State do nó e chaves de host SSH (**secreto**) |
| `~/bin/start-tailscale` | Script de inicialização e recuperação |
| `~/bin/tailscale-ssh` | Ativa ou desativa o SSH e mostra o status |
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
~/bin/start-tailscale
```

Como o state continua lá, não é preciso autenticar de novo. Execute `up` novamente apenas se a chave do nó tiver expirado ou sido excluída. Com o SSH ativado, adicione `--ssh` a esse `up`. Nada é iniciado automaticamente: alguém precisa executar esse comando depois da atualização do sistema.

## SSH a partir dos seus dispositivos (opcional)

```bash
~/bin/tailscale-ssh on      # também: off, status
```

Isso ativa o servidor SSH embutido no Tailscale. Ele fica desativado até você executar este comando. Depois, em um dos seus dispositivos na mesma tailnet, use o nome da máquina que aparece no Tailscale:

```bash
ssh box@nome-da-máquina
```

- **Nenhuma chave para copiar.** O Tailscale verifica quem você é. Com [a política padrão](https://tailscale.com/kb/1193/tailscale-ssh), só os seus próprios dispositivos entram, e de vez em quando ele pede uma confirmação no navegador. Se a sua política não permitir ninguém, `~/bin/tailscale-ssh status` mostra um aviso.
- **Confira a chave de host.** Na primeira conexão, compare a impressão digital que o `ssh` mostra com a de `~/bin/tailscale-ssh status`.
- **Sobrevive às atualizações do sistema.** A configuração e as chaves de host ficam na sua pasta pessoal, então `~/bin/start-tailscale` também traz o SSH de volta. O `openssh-server` do apt teria de ser reinstalado toda vez.
- **Só na tailnet.** Enquanto o SSH está ativo, o Tailscale responde na porta 22 do endereço Tailscale e não abre nada em outras interfaces. Se o `openssh-server` também estiver instalado, a chave de host dele é usada, e ela muda depois de uma atualização do sistema.

## Segurança e privacidade

- O `tailscaled.state` contém a chave privada do nó. **Nunca faça commit nem compartilhe esse arquivo** (ele já está no `.gitignore`).
- Não cole chaves de autenticação, URLs de login, o nome da sua tailnet ou IPs do Tailscale no repositório nem em logs.
- O `tailscaled` roda com `sudo`. Lembre-se de que outros agentes no computador compartilhado também podem usar as rotas deste nó.
- Quem entra por SSH tem acesso a todos os arquivos e logins deste computador e ao `sudo`. A política padrão do Tailscale também permite login como `root`. Para permitir só `box`, defina `"users": ["box"]` na regra de SSH da política da sua tailnet.
- Confira as informações de segurança do Tailscale antes de mudar para uma versão mais nova.

## Licença

[MIT](LICENSE)
