<h1 align="center">grokbot-tailscale</h1>

<p align="center"><a href="https://github.com/hiyukoim/grokbot-tailscale/stargazers"><img src="https://img.shields.io/github/stars/hiyukoim/grokbot-tailscale?style=flat&logo=github" alt="GitHub Stars"></a></p>

<p align="center"><a href="README.md">English</a> · <a href="README.ja.md">日本語</a> · 한국어 · <a href="README.zh-CN.md">简体中文</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.es.md">Español</a> · <a href="README.id.md">Bahasa Indonesia</a> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.tr.md">Türkçe</a></p>

Grok Bot의 공유 Linux 컴퓨터에서 **OS가 업데이트될 때마다 Tailscale이 사라지는 문제**를 막기 위한 최소 구성입니다. root apt 패키지나 systemd를 쓰지 않고, 공식 정적 바이너리와 Tailscale 노드 상태(state)를 영구 영역인 `$HOME`(`/home/box`) 아래에 둡니다. 그래서 OS 디스크가 교체되어도 **명령 한 번으로, 재인증 없이** 같은 노드로 복귀할 수 있습니다.

[dots-tailscale](https://github.com/abruption/dots-tailscale)의 접근 방식을 참고했지만, 통신용 shim은 쓰지 않습니다. Tailscale을 유지하고, 켜 두면 내 기기에서 이 컴퓨터로 SSH 접속도 할 수 있습니다. Tailscale 공식 도구가 아닌 개인 프로젝트입니다.

**대상 버전:** Tailscale `1.106.6`(`TAILSCALE_VERSION`으로 변경 가능). `install.sh`는 `pkgs.tailscale.com`에 공개된 `.sha256`으로 아카이브를 검증합니다. `.sha256`을 받지 못하면 경고를 출력하고 검증 없이 계속 진행합니다. 또한 체크섬이 일치한다는 것만으로 배포자의 진위가 보장되지는 않습니다.

**동작 확인:** 제작자가 Grok Bot의 월 30달러 플랜에서 동작을 확인했습니다. 선택 기능인 SSH는 아직 Linux 컨테이너에서만 테스트했으며 Grok Bot에서는 테스트하지 않았습니다.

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
| DNS를 건드리지 않음 | 첫 `up`은 `--accept-dns=false`로 실행 |
| SSH(선택) | `~/bin/tailscale-ssh on`으로 Tailscale 내장 SSH를 켭니다. 기본값은 꺼짐이며 키 파일과 비밀번호가 필요 없습니다 |

## 파일 위치

| 경로 | 역할 |
|---|---|
| `~/.local/bin/tailscale`, `~/.local/bin/tailscaled` | 공식 바이너리 |
| `~/.local/share/tailscale/` | 노드 state와 SSH 호스트 키(**비밀 정보**) |
| `~/bin/start-tailscale` | 시작 및 복귀용 스크립트 |
| `~/bin/tailscale-ssh` | SSH 켜기, 끄기, 상태 표시 |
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
~/bin/start-tailscale
```

state가 남아 있으므로 다시 인증할 필요가 없습니다. 노드 키가 만료되었거나 삭제된 경우에만 `up`을 다시 실행하세요. SSH를 켜 둔 경우에는 그 `up`에 `--ssh`를 추가하세요. 자동으로 시작되지는 않으므로, OS 업데이트 후 누군가 이 명령을 실행해야 합니다.

## 내 기기에서 SSH로 접속(선택)

```bash
~/bin/tailscale-ssh on      # 그 밖에 off, status
```

Tailscale에 내장된 SSH 서버를 켭니다. 이 명령을 실행하기 전까지는 꺼져 있습니다. 그런 다음 같은 tailnet에 있는 내 기기에서 Tailscale에 표시되는 머신 이름으로 접속합니다.

```bash
ssh box@머신-이름
```

- **키를 복사할 필요가 없습니다.** 본인 확인은 Tailscale이 합니다. [기본 정책](https://tailscale.com/kb/1193/tailscale-ssh)에서는 내 기기만 접속할 수 있고, 가끔 브라우저에서 확인을 요청합니다. 정책에서 아무도 허용하지 않으면 `~/bin/tailscale-ssh status`에 경고가 표시됩니다.
- **호스트 키를 확인하세요.** 처음 접속할 때 `ssh`가 보여 주는 지문을 `~/bin/tailscale-ssh status`의 지문과 비교하세요.
- **OS 업데이트 후에도 유지됩니다.** 설정과 호스트 키가 홈 폴더에 있으므로 `~/bin/start-tailscale`만 실행하면 SSH도 돌아옵니다. apt의 `openssh-server`는 매번 다시 설치해야 합니다.
- **tailnet 안에서만 열립니다.** SSH가 켜져 있는 동안 Tailscale 주소의 22번 포트는 Tailscale이 응답하며, 다른 인터페이스에는 아무것도 열지 않습니다. `openssh-server`도 설치되어 있으면 그 호스트 키가 사용되고, 이 키는 OS 업데이트 후 바뀝니다.

## 보안 / 개인정보

- `tailscaled.state`에는 노드의 개인 키가 들어 있습니다. **절대 커밋하거나 공유하지 마세요**(`.gitignore`에 등록되어 있습니다).
- 인증 키, 로그인 URL, tailnet 이름, Tailscale IP를 저장소나 로그에 붙여 넣지 마세요.
- `tailscaled`는 `sudo`로 실행됩니다. 공유 컴퓨터의 다른 에이전트도 이 노드의 경로를 사용할 수 있다는 점에 유의하세요.
- SSH로 접속한 사람은 이 컴퓨터의 모든 파일과 로그인 정보, 그리고 `sudo`까지 쓸 수 있습니다. Tailscale의 기본 정책은 `root` 로그인도 허용합니다. `box`만 허용하려면 tailnet 정책의 SSH 규칙에 `"users": ["box"]`를 지정하세요.
- 버전을 올리기 전에 Tailscale의 보안 정보를 확인하세요.

## 라이선스

[MIT](LICENSE)
