<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="../../README.md">English</a> · <a href="README.ja.md">日本語</a> · 한국어 · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Grok Bot의 공유 Linux 컴퓨터에서 **OS가 업데이트될 때마다 Tailscale이 사라지는 문제**를 막기 위한 최소 구성입니다. root apt 패키지나 systemd를 쓰지 않고, 공식 정적 바이너리와 Tailscale 노드 상태(state)를 영구 영역인 `$HOME`(`/home/box`) 아래에 둡니다. 그래서 OS 디스크가 교체되어도 **명령 한 번으로, 재인증 없이** 같은 노드로 복귀할 수 있습니다.

[dots-tailscale](https://github.com/abruption/dots-tailscale)의 접근 방식을 참고했지만, SSH 서버나 통신용 shim은 포함하지 않고 Tailscale을 유지하는 기능에만 집중했습니다. Tailscale 공식 도구가 아닌 개인 프로젝트입니다.

**대상 버전:** Tailscale `1.106.6`(`TAILSCALE_VERSION`으로 변경 가능). `install.sh`는 `pkgs.tailscale.com`에 공개된 `.sha256`으로 아카이브를 검증합니다. `.sha256`을 받지 못하면 경고를 출력하고 검증 없이 계속 진행합니다. 또한 체크섬이 일치한다는 것만으로 배포자의 진위가 보장되지는 않습니다.

**동작 확인:** 제작자가 Grok Bot의 월 30달러 플랜에서 동작을 확인했습니다.

## 왜 사라지나요

| 영역 | OS 업데이트 시 | 들어 있는 것 |
|---|---|---|
| `/`(`/usr`, `/var`, `/etc`) | **새 베이스 이미지로 통째로 교체** | apt로 설치한 `tailscale`, `/var/lib/tailscale`, apt hold 설정, systemd 유닛 |
| `/home/box`, `/workspace` | **그대로 유지** | 이 저장소가 설치하는 바이너리와 state |

apt hold나 공식 apt 저장소로는 막을 수 없습니다. 패키지 DB까지 통째로 교체되기 때문입니다.

## 기능

| 기능 | 내용 |
|---|---|
| 홈 디렉터리에 설치 | `tailscale` / `tailscaled`를 `~/.local/bin`에 설치(amd64 / arm64 자동 판별) |
| state 유지 | `--state` / `--statedir`를 `~/.local/share/tailscale`로 고정(`700`, state 파일은 `600`) |
| 멱등 실행 | `tailscaled`가 이미 실행 중이면 실행 중인 프로세스만 표시하고 종료 |
| TUN → userspace 폴백 | TUN으로 시작할 수 없는 환경에서는 `--tun=userspace-networking`으로 다시 시작 |
| 감시 | `tailscale-keepalive`가 20초마다 확인해 `tailscaled`가 멈추면 다시 시작하고, 메모리가 부족할 때 강제 종료될 가능성을 줄임 |
| DNS를 건드리지 않음 | 첫 `up`은 `--accept-dns=false`로 실행 |

## 파일 위치

| 경로 | 역할 |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | 공식 바이너리 |
| `~/.local/share/tailscale/` | 노드 state(**비밀 정보**) |
| `~/bin/start-tailscale` | 시작 및 복귀용 스크립트 |
| `~/bin/tailscale-keepalive` | 감시 스크립트 |
| `~/bin/npm-sh` | 감시 스크립트도 시작하는 npm용 셸(선택 사항) |
| `/var/run/tailscale/tailscaled.sock` | 소켓(OS 영역, 매번 다시 생성) |
| `/tmp/tailscaled.log` | 로그 |

## 최초 설치와 인증

```bash
git clone https://github.com/hiyukoim/grokbot-tailscale.git && cd grokbot-tailscale
./install.sh                      # TAILSCALE_VERSION=1.106.6 ./install.sh 도 가능
~/bin/start-tailscale
sudo ~/.local/bin/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
# 표시된 로그인 URL을 열어 이 컴퓨터를 승인
```

## OS 업데이트 후 복귀(명령 한 번)

```bash
~/bin/tailscale-keepalive
```

state가 남아 있으므로 다시 인증할 필요가 없습니다. 노드 키가 만료되었거나 삭제된 경우에만 `up`을 다시 실행하세요. Tailscale을 쓸 수 있게 되면 `tailscale: Running`이 표시됩니다. 언제 실행해도 안전합니다.

## 자동 시작

이 컴퓨터에는 systemd도, 사용자가 쓸 수 있는 부팅 훅도 없습니다. `./install.sh --autostart`를 사용하면 `~/.npmrc`에 `script-shell=~/bin/npm-sh`(실제로는 전체 경로)가 추가됩니다. 봇이 깨어나면 npm 기반 커넥터가 시작되고, 이때 감시 스크립트도 시작됩니다. 그런 커넥터가 있는 봇이 깨어나기 전까지 Tailscale은 꺼져 있습니다. 이 설정은 모든 `npm` / `npx` 명령에 적용됩니다. 되돌리려면 해당 줄을 삭제하세요.

## 보안 / 개인정보

- `tailscaled.state`에는 노드의 개인 키가 들어 있습니다. **절대 커밋하거나 공유하지 마세요**(`.gitignore`에 등록되어 있습니다).
- 인증 키, 로그인 URL, tailnet 이름, Tailscale IP를 저장소나 로그에 붙여 넣지 마세요.
- `tailscaled`는 `sudo`로 실행됩니다. 공유 컴퓨터의 다른 에이전트도 이 노드의 경로를 사용할 수 있다는 점에 유의하세요.
- 버전을 올리기 전에 Tailscale의 보안 정보를 확인하세요.

## 라이선스

[MIT](../../LICENSE)
