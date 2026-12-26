<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · Español · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Una configuración mínima para evitar que **Tailscale desaparezca con cada actualización del sistema operativo** en el equipo Linux compartido de Grok Bot. No usa paquetes apt de root ni systemd. Los binarios estáticos oficiales y el estado (state) del nodo de Tailscale se guardan en `$HOME` (`/home/box`), que es persistente. Así, aunque se reemplace el disco del sistema, puedes volver como el mismo nodo con **un solo comando y sin autenticarte de nuevo**.

El enfoque está inspirado en [dots-tailscale](https://github.com/abruption/dots-tailscale), pero este proyecto no necesita shim de comunicación. Mantiene Tailscale de forma persistente y, si lo activas, te permite entrar en el equipo por SSH desde tus propios dispositivos. Es un proyecto personal, no una herramienta oficial de Tailscale.

**Versión utilizada:** Tailscale `1.106.6` (se puede cambiar con `TAILSCALE_VERSION`). `install.sh` comprueba el archivo con el `.sha256` publicado en `pkgs.tailscale.com`. Si no puede descargar el `.sha256`, muestra una advertencia y continúa sin la comprobación. Además, que el checksum coincida no demuestra por sí solo quién publicó el archivo.

**Probado en:** el plan de Grok Bot de 30 dólares al mes, como parte de este proyecto. La parte opcional de SSH solo se ha probado hasta ahora en contenedores Linux, no en Grok Bot.

## Por qué desaparece

| Área | Al actualizar el sistema | Qué contiene |
|---|---|---|
| `/` (`/usr`, `/var`, `/etc`) | **Se reemplaza por completo con una nueva imagen base** | `tailscale` instalado con apt, `/var/lib/tailscale`, la configuración de hold de apt, unidades de systemd |
| `/home/box`, `/workspace` | **Se conservan tal cual** | Los binarios y el state que instala este repositorio |

Ni un hold de apt ni el repositorio apt oficial lo evitan, porque también se reemplaza toda la base de datos de paquetes.

## Funciones

| Función | Qué hace |
|---|---|
| Instalación en la carpeta personal | Coloca `tailscale` / `tailscaled` en `~/.local/bin` (detecta amd64 / arm64) |
| State persistente | Fija `--state` / `--statedir` en `~/.local/share/tailscale` (`700`, archivo de state `600`) |
| Inicio idempotente | Si `tailscaled` ya está en ejecución, solo muestra el proceso activo y termina |
| Alternativa TUN → userspace | Donde no se puede iniciar con TUN, lo reinicia con `--tun=userspace-networking` |
| No toca el DNS | El primer `up` usa `--accept-dns=false` |
| SSH (opcional) | `~/bin/tailscale-ssh on` activa el SSH integrado en Tailscale. Desactivado por defecto, sin archivos de clave ni contraseñas |

## Ubicación de los archivos

| Ruta | Función |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | Binarios oficiales |
| `~/.local/share/tailscale/` | State del nodo y claves de host SSH (**secreto**) |
| `~/bin/start-tailscale` | Script de inicio y recuperación |
| `~/bin/tailscale-ssh` | Activa o desactiva SSH y muestra su estado |
| `/var/run/tailscale/tailscaled.sock` | Socket (en el disco del sistema, se crea de nuevo cada vez) |
| `/tmp/tailscaled.log` | Registro |

## Primera instalación y autenticación

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # o bien: TAILSCALE_VERSION=1.106.6 ./install.sh
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# Abre la URL de inicio de sesión que aparece y aprueba este equipo
```

## Después de una actualización del sistema (un comando)

```bash
~/bin/start-tailscale
```

Como el state se conserva, no hace falta autenticarse de nuevo. Vuelve a ejecutar `up` solo si la clave del nodo ha caducado o se ha eliminado. Si tienes SSH activado, añade `--ssh` a ese `up`. Nada se inicia automáticamente: alguien tiene que ejecutar este comando después de la actualización del sistema.

## SSH desde tus propios dispositivos (opcional)

```bash
~/bin/tailscale-ssh on      # también: off, status
```

Esto activa el servidor SSH integrado en Tailscale, que permanece desactivado hasta que ejecutes este comando. Después, desde uno de tus dispositivos en la misma tailnet, usa el nombre del equipo que aparece en Tailscale:

```bash
ssh box@nombre-del-equipo
```

- **No hay claves que copiar.** Tailscale comprueba quién eres. Con [su política predeterminada](https://tailscale.com/kb/1193/tailscale-ssh) solo entran tus propios dispositivos, y de vez en cuando te pide confirmar en el navegador. Si tu política no permite entrar a nadie, `~/bin/tailscale-ssh status` muestra una advertencia.
- **Comprueba la clave de host.** En la primera conexión, compara la huella que muestra `ssh` con la de `~/bin/tailscale-ssh status`.
- **Sobrevive a las actualizaciones del sistema.** El ajuste y las claves de host están en tu carpeta personal, así que `~/bin/start-tailscale` también recupera SSH. El `openssh-server` de apt habría que reinstalarlo cada vez.
- **Solo en la tailnet.** Mientras SSH está activado, Tailscale responde en el puerto 22 de la dirección de Tailscale y no abre nada en otras interfaces. Si también está instalado `openssh-server`, se usa su clave de host, que cambia después de una actualización del sistema.

## Seguridad y privacidad

- `tailscaled.state` contiene la clave privada del nodo. **Nunca lo incluyas en un commit ni lo compartas** (ya está en `.gitignore`).
- No pegues claves de autenticación, URL de inicio de sesión, el nombre de tu tailnet ni IP de Tailscale en el repositorio o en los registros.
- `tailscaled` se ejecuta con `sudo`. Ten en cuenta que otros agentes del equipo compartido también pueden usar las rutas de este nodo.
- Quien entra por SSH tiene acceso a todos los archivos e inicios de sesión de este equipo y a `sudo`. La política predeterminada de Tailscale también permite iniciar sesión como `root`. Para permitir solo `box`, pon `"users": ["box"]` en la regla de SSH de la política de tu tailnet.
- Consulta la información de seguridad de Tailscale antes de pasar a una versión más reciente.

## Licencia

[MIT](LICENSE)
