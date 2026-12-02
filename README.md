# 녹화방송: 치지직 만들기 ⑥ 도메인·OCI 배포와 앱

방송을 올리고 시청하는 웹 서비스다. 시청은 누구나 하고, 방송을 만들거나 댓글을 쓰거나 후원하려면 로그인한다. 화면과 서버 모두 Rust [Dioxus](https://dioxuslabs.com) 0.7 fullstack 크레이트 하나로 만들었다.

- **1단계 (녹화 방송)**: 제목과 MP4 영상을 올려 방송을 등록하고, 목록에서 골라 상세 화면에서 재생한다.
- **2단계 (라이브 방송)**: 휴대폰 브라우저에서 카메라·마이크로 라이브 방송을 송출하고, 다른 사람은 컴퓨터나 휴대폰 브라우저에서 1초 안팎의 지연으로 시청한다.
- **3단계 (로그인·권한과 댓글)**: 회원가입·로그인이 생겼다. 방송을 만든 사용자가 그 방송의 소유자가 되어 제목 수정, 삭제, 송출과 종료를 소유자만 한다. 로그인한 사용자는 방송에 댓글을 남기고 자기 댓글을 지운다.
- **4단계 (후원)**: 로그인한 사용자가 방송 상세 화면에서 그 방송의 소유자에게 후원한다. 결제는 토스페이먼츠 **테스트 모드**로 하므로 실제 돈은 나가지 않는다. 서버가 토스에 직접 승인 확인을 한 뒤에만 후원이 확정되고, 상세 화면에 후원 합계와 내역이 보인다.

- **6단계 (도메인·OCI 배포와 앱)**: 1~4단계 서비스를 오라클 클라우드(OCI) Always Free VM에 올려 **https://chzzk.haroobuzii.com** 으로 공개했다. Windows·macOS 앱과 iOS 앱(TestFlight)을 만들어 [다운로드 페이지](https://chzzk.haroobuzii.com/download)로 배포한다. main에 올리면 테스트, 서버 배포, 앱 빌드가 자동으로 돈다.

"치지직 만들기" 과제의 6단계(⑥)까지 한 상태이며, 1~4단계 기능을 그대로 유지하며 확장했다. ⑤(로컬 오토스케일)는 ⑥ 뒤에 따로 한다. 화면에 보이는 서비스 이름은 "녹화방송"이고, 실제 치지직의 로고·이름·색은 쓰지 않는다.

용어(방송, 녹화 방송, 라이브 방송, 방송 상태, 송출, 시청, 방송 번호, 사용자, 로그인, 소유자, 댓글, 작성자, 후원, 후원자, 주문서, 승인 확인, 승인 통지, 배포 서버, 앱, 다운로드 페이지)는 [GLOSSARY.md](GLOSSARY.md)를 따른다. 과제 이름의 "도네이션"을 이 문서와 화면에서는 "후원"이라고, 과제 원문의 "클라이언트"를 "앱"이라고 부른다. 2단계의 "송출 키"는 3단계에서 소유자 확인으로 바뀌어 없어졌다.

## 6단계 구현 범위

### 공개 주소

| 무엇 | 주소 |
|---|---|
| 서비스(웹) | https://chzzk.haroobuzii.com |
| 다운로드 페이지 | https://chzzk.haroobuzii.com/download (머리글의 "앱 다운로드") |
| 상태 확인 | https://chzzk.haroobuzii.com/healthz |
| 앱 파일(고정 주소, 언제나 최신) | `https://github.com/haroobuzii/chzzk/releases/download/app-latest/<파일 이름>` |

배포 서버에서도 토스페이먼츠는 **테스트 모드**다. 후원해도 실제로 돈이 나가지 않는다.

### 무엇을 했나

| 기능 | 내용 |
|---|---|
| 배포 서버 | OCI 싱가포르 리전의 Always Free ARM VM 한 대에 Docker Compose로 Caddy, 앱, PostgreSQL, MediaMTX를 띄운다([ADR 0008](docs/adr/0008-oci-vm-compose-caddy-ci-deploy.md)). 1~4단계 기능(방송·계정·댓글·후원)이 그대로 돈다. |
| 도메인과 HTTPS | Cloudflare에서 산 `haroobuzii.com`의 하위 주소 `chzzk.haroobuzii.com`이 VM을 가리킨다. Caddy가 Let's Encrypt 인증서를 자동으로 받아 HTTPS로 제공하고, `http://`는 `https://`로 옮긴다(308). |
| 상태 확인 `GET /healthz` | DB에 간단한 질의가 되면 200, 안 되면 503. 본문은 `{status, db, mediamtx, version}`이다. MediaMTX 관리 API에 닿지 않으면 `mediamtx: "unreachable"`이지만 녹화·로그인은 되므로 200이다. `version`은 이미지를 만든 커밋 해시다. |
| 실행 설정 | 서비스 주소(`DOMAIN`), 서버 공인 IP(`PUBLIC_IP`), 비밀 값(DB 비밀번호, 토스 키), TestFlight 링크는 모두 서버의 `.env`로 넣는다([deploy/.env.example](deploy/.env.example)). |
| 라이브 송출 | 서버에 공인 IP가 있어 휴대폰이 LTE·5G나 다른 와이파이에 있어도 송출·시청된다. 2단계의 "같은 와이파이" 조건은 내 컴퓨터에서 개발할 때만 해당한다. |
| 앱 | Windows·macOS·iOS 앱을 같은 Dioxus 코드로 만들었다. 배포 서버의 방송 목록을 보고, 녹화 방송을 재생하고, 라이브 방송을 시청한다. 로그인·댓글·후원은 "웹에서 열기"로 기본 브라우저에서 한다([ADR 0009](docs/adr/0009-apps-view-only-open-web.md)). 앱용으로 공개 읽기(목록·단건·영상)와 시청 연결(WHEP)에만 CORS를 열었고, 쿠키는 허용하지 않는다. |
| 다운로드 페이지 `/download` | OS별 파일 링크, 지원 아키텍처, 설치·실행 방법, iOS TestFlight 링크(설정 값, 없으면 "준비 중")를 보여 준다. |
| 자동 검사·배포 | main에 올리면 GitHub Actions가 검사·테스트 뒤 서버를 새 버전으로 바꾸고, 데스크톱 앱을 Release `app-latest`에, iOS 앱을 TestFlight에 올린다. 맥 앱은 Developer ID로 서명·공증한다([ADR 0010](docs/adr/0010-apple-developer-testflight-signing.md)). |

### 6단계 범위 밖

- 안드로이드 앱, App Store 정식 출시(TestFlight 공개 링크까지만 한다)
- Windows 코드 서명. 유료 인증서가 필요해 하지 않았다. 처음 실행할 때 SmartScreen 경고가 나온다.
- 앱 안의 로그인·댓글·후원·등록·송출. 웹에서 연다([ADR 0009](docs/adr/0009-apps-view-only-open-web.md)).
- 여러 인스턴스, 오토스케일, 로드 밸런서(⑤에서 로컬로 한다)
- DB 백업 자동화, 모니터링·알림 서비스(상태 확인 주소까지만)
- CDN, Cloudflare 프록시(아래 "DNS"처럼 DNS only로 둔다)
- 실제 결제(토스 라이브 키)

### 도메인

| 항목 | 값 |
|---|---|
| 도메인 | `haroobuzii.com` (등록함). 이 서비스는 하위 주소 `chzzk.haroobuzii.com`을 쓴다. |
| 등록 업체 | Cloudflare Registrar (2026-11-23 구매) |
| 최초 등록 비용 | $11.17 (1년) |
| 갱신 비용 | $11.17/년, 자동 갱신 켬 |

Cloudflare Registrar는 등록 기관 원가로 팔고, 그 도메인은 Cloudflare 네임서버(DNS)를 쓴다.

### DNS

Cloudflare 대시보드 → `haroobuzii.com` → **DNS → Records**에 레코드 하나를 둔다.

| 유형 | 이름 | 값 | 프록시 |
|---|---|---|---|
| A | `chzzk` | `129.221.239.104` (VM 공인 IP) | **끔 (DNS only, 회색 구름)** |

프록시(주황 구름)를 끄는 이유
- 무료 플랜 프록시는 업로드 본문을 100 MB로 막는다(413). 녹화 방송은 2 GiB까지 올린다.
- 프록시는 HTTP(S)만 나른다. 라이브 영상(WebRTC, UDP 8189)은 지나가지 못한다.
- Caddy가 Let's Encrypt 인증서를 받을 때 쓰는 HTTP·TLS 챌린지가 서버에 그대로 닿아야 한다.

확인: `dig +short chzzk.haroobuzii.com @1.1.1.1`이 `129.221.239.104`를 돌려준다.

### HTTPS

- 서버의 [deploy/compose.yml](deploy/compose.yml)에 있는 Caddy(`caddy:2.11`)가 80·443번을 받는다.
- `.env`의 `DOMAIN`(`chzzk.haroobuzii.com`)으로 Let's Encrypt 인증서를 자동으로 받고 갱신한다. 인증서는 Docker 볼륨에 두어 다시 띄워도 남는다.
- `http://`로 들어오면 `308 Permanent Redirect`로 `https://`에 보낸다.
- 앱 컨테이너로 넘길 때 `X-Forwarded-Proto: https`를 붙여, 앱이 로그인 쿠키에 `Secure`를 붙인다.
- 2 GiB 업로드를 위해 요청 본문 한도를 앱과 같게 두고, 휴대폰 망에서 업로드가 잠깐 멈춰도 끊지 않게 본문 읽기 대기 시간을 늘렸다.
- 앱과 MediaMTX의 HTTP 포트는 밖에 열지 않는다. 밖에서 닿는 것은 Caddy(80·443)와 라이브 영상(UDP 8189)뿐이다.

확인: `curl -sI http://chzzk.haroobuzii.com/`이 308과 `Location: https://chzzk.haroobuzii.com/`을, `curl -s https://chzzk.haroobuzii.com/healthz`가 `{"db":"ok","mediamtx":"ok","status":"ok","version":"<커밋 해시>"}`를 돌려준다.

### OCI VM

| 항목 | 값 |
|---|---|
| 리전 | 싱가포르 `ap-singapore-1` (홈 리전, 가용 영역 1개) |
| shape | `VM.Standard.A1.Flex` (ARM64, Ampere) |
| OCPU·메모리 | 2 OCPU · 12 GB |
| OS | Ubuntu 24.04 (aarch64, Canonical 이미지) |
| 부트 볼륨 | 100 GB |
| 네트워크 | VCN `chzzk-vcn`(10.0.0.0/16), 인터넷 게이트웨이, 공개 서브넷(10.0.0.0/24), 공인 IP |
| 들어오는 포트 | TCP 22(SSH)·80(HTTP)·443(HTTPS), UDP 8189(라이브 영상) |

**Always Free 선택 근거** ([Oracle 문서](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm), 조사 메모 [docs/deploy-notes.md](docs/deploy-notes.md))

- Always Free 컴퓨트는 **홈 리전**에서만 만들 수 있다. 계정의 홈 리전이 싱가포르라 싱가포르에 만들었다(홈 리전은 바꿀 수 없다).
- A1의 무료 한도는 월 1,500 OCPU시간·9,000 GB시간, 곧 **2 OCPU·12 GB**다. 계정에 다른 A1 인스턴스가 없어 한도를 이 VM 한 대에 다 썼다. 무료로 쓸 수 있는 가장 큰 서버다.
- 부트 볼륨 100 GB는 무료 블록 스토리지 한도(부트+블록 합쳐 200 GB) 안이다. 녹화 영상을 여기에 저장한다.
- 무료 대안인 `VM.Standard.E2.1.Micro`(AMD)는 메모리가 1 GB라 앱, PostgreSQL, MediaMTX, Caddy를 함께 돌리기에 부족해 쓰지 않았다.
- 우리가 쓰는 Docker 이미지(앱, `postgres:17`, `caddy:2.11`, `bluenviron/mediamtx:1.21.3`)는 모두 arm64를 제공한다. 앱 이미지는 GitHub의 ARM64 러너가 만든다.

**재고 부족과 Pay As You Go**

- 처음에는 A1을 만들 때 `Out of host capacity`(홈 리전에 무료 shape 재고 없음) 오류가 계속 났다. 싱가포르는 가용 영역이 하나라 다른 영역으로 옮길 수도 없었다.
- Oracle 문서가 권하는 대로 계정을 **Pay As You Go**로 업그레이드한 뒤 VM이 만들어졌다. 업그레이드해도 Always Free 리소스는 과금되지 않는다.
- 무료 shape만 만들었고, 청구 화면에서 이번 달 비용이 **0.0**인 것을 확인했다.
- 무료 범위를 넘는 청구가 생기면 바로 알 수 있게 **$1 예산(Budget)과 메일 알림**을 걸었다.

**유휴 인스턴스 회수 조건**

Oracle은 Always Free 인스턴스가 7일 동안 아래를 **모두** 만족하면 유휴로 보고 회수할 수 있다.

- CPU 사용률(95번째 백분위) 20% 미만
- 네트워크 사용률 20% 미만
- 메모리 사용률 20% 미만(A1에만 적용)

트래픽이 적은 과제 서버는 이 조건에 걸릴 수 있다. 회수되면 VM을 다시 만들어야 하므로, 아래 재현 절차를 스크립트로 저장소에 남겼다.

### 배포 서버 구성

```
인터넷 ──HTTPS 443 / HTTP 80──► Caddy ──► 앱 (ghcr.io/haroobuzii/chzzk, 8080) ──► PostgreSQL (볼륨)
   │                         (Let's Encrypt)    │  └─ 영상 보관 폴더 (볼륨)
   │                                            └─ WHIP/WHEP 중계·상태 감시 ──► MediaMTX (8889·9997, 서버 안에서만)
   └──── UDP 8189 (라이브 영상) ────────────────────────────────────────────────► MediaMTX
```

- 서버의 `/srv/chzzk`에는 [deploy/compose.yml](deploy/compose.yml)(Caddy·MediaMTX 설정 포함)과 `.env` 두 파일만 있다. 로컬 개발용 `docker-compose.yml`과 따로 둔다.
- MediaMTX는 VM 안에서 공인 IP가 보이지 않아, `.env`의 `PUBLIC_IP`를 추가 ICE 후보(`MTX_WEBRTCADDITIONALHOSTS`)로 넘긴다.
- 방화벽은 두 겹이다. VCN 보안 목록과 Ubuntu 이미지 안의 iptables 둘 다 열어야 한다(cloud-init이 연다).

### 재현 절차

OCI 계정, 이 저장소, Cloudflare에 등록한 도메인이 있다고 본다. 자세한 설명은 [docs/deploy.md](docs/deploy.md)에 있다.

1. **준비(내 컴퓨터)**: [OCI CLI](https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm)를 설치하고 `oci setup config`로 API 키와 `~/.oci/config`를 만든다. 서버 관리용 SSH 키를 만든다.

   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/chzzk_oci
   ```

2. **인프라 만들기**: 스크립트가 VCN, 인터넷 게이트웨이, 공개 서브넷, 보안 목록(22·80·443/TCP, 8189/UDP), VM을 만들고 공인 IP를 출력한다. 이미 있는 것은 다시 만들지 않으므로 `Out of host capacity`가 나면 그대로 다시 실행한다.

   ```bash
   deploy/oci/create-infra.sh ~/.ssh/chzzk_oci.pub
   ```

3. **서버 준비(cloud-init, 자동)**: VM이 처음 켜질 때 [deploy/oci/cloud-init.yaml](deploy/oci/cloud-init.yaml)이 Docker 설치, iptables에 80·443·UDP 8189 열기, `/srv/chzzk` 만들기를 한다. 몇 분 뒤 확인한다.

   ```bash
   ssh -i ~/.ssh/chzzk_oci ubuntu@<공인 IP> 'docker --version && ls -ld /srv/chzzk'
   ```

4. **서버 `.env`(비밀 값)**: 운영용 compose와 예시 파일을 올리고 채운다. DB 비밀번호는 서버에서 무작위로 만들어 화면에 찍지 않는다.

   ```bash
   scp -i ~/.ssh/chzzk_oci deploy/compose.yml ubuntu@<공인 IP>:/srv/chzzk/compose.yml
   scp -i ~/.ssh/chzzk_oci deploy/.env.example ubuntu@<공인 IP>:/srv/chzzk/.env
   ssh -i ~/.ssh/chzzk_oci ubuntu@<공인 IP>
   cd /srv/chzzk && chmod 600 .env
   sed -i "s/^DB_PASSWORD=.*/DB_PASSWORD=$(openssl rand -hex 24)/" .env
   nano .env   # PUBLIC_IP=<공인 IP>, DOMAIN, 토스 테스트 키(test_ck_…, test_sk_…), TESTFLIGHT_URL
   ```

5. **DNS**: 위 "DNS"처럼 Cloudflare에 `chzzk` A 레코드를 공인 IP로, **DNS only**로 넣는다. `dig +short`로 IP가 나오는지 본다.

6. **첫 배포**
   1. GitHub Secrets에 배포 전용 SSH 키, 서버 주소, known_hosts를 넣는다([docs/deploy.md](docs/deploy.md) "배포 전용 SSH 키 만들기").
   2. main에 올리거나 Actions의 "서버 배포"를 손으로 돌린다. 처음 한 번은 GHCR 패키지가 비공개로 만들어져 서버가 받지 못하므로, 패키지를 **Public**으로 바꾸고 실패한 작업을 다시 돌린다(같은 문서 "GHCR 패키지 공개").
   3. 서버에서 Caddy가 인증서를 받으면 끝난다. `curl -s https://chzzk.haroobuzii.com/healthz`가 200이고 `version`이 방금 올린 커밋이다.

앱 Secrets(맥 서명·공증, iOS TestFlight)는 [docs/desktop-release.md](docs/desktop-release.md)에 넣는 법이 있다. 없으면 맥 앱은 서명 없이 만들어지고 iOS 작업은 건너뛴다.

### 자동 배포 흐름

main에 푸시하면 세 워크플로가 함께 돈다. 셋 다 먼저 [ci.yml](.github/workflows/ci.yml)의 검사를 부르고, 하나라도 실패하면 배포·빌드는 돌지 않는다.

```
main 푸시
 ├─ ci.yml: actionlint, shellcheck, 운영용 compose 검사, fmt, 빌드 검사(웹·서버·앱), 테스트, README 개수, 비밀 키 검사
 ├─ deploy.yml (서버 배포, 한 번에 하나)
 │    1. ubuntu-24.04-arm 러너에서 ARM64 이미지 빌드
 │    2. GHCR에 ghcr.io/haroobuzii/chzzk:<짧은 커밋 해시>와 :latest로 올림
 │    3. SSH로 서버에 들어가 compose.yml을 덮어쓰고 .env의 IMAGE_TAG를 새 해시로 바꾼 뒤 docker compose pull && up -d
 │    4. https://chzzk.haroobuzii.com/healthz 의 version이 새 해시가 될 때까지 기다림(5분 넘으면 실패)
 ├─ app-release.yml (데스크톱 앱)
 │    windows-latest → chzzk-windows-x64.msi
 │    macos-15 → chzzk-macos-arm64.dmg, macos-15-intel → chzzk-macos-x64.dmg (Developer ID 서명·공증·staple)
 │    세 파일이 다 만들어지면 Release app-latest에 같은 이름으로 덮어 올리고 태그를 이 커밋으로 옮김
 └─ ios-testflight.yml (iOS 앱)
      macos-15 → 빌드·Apple Distribution 서명 → .ipa → TestFlight 업로드(빌드 번호 = 실행 번호)
```

되돌리려면 서버 `.env`의 `IMAGE_TAG`를 이전 해시로 바꾸고 `docker compose pull app && docker compose up -d` 한다.

### 비밀 값 위치

실제 값은 저장소에 없다. 저장소에는 자리표시자([deploy/.env.example](deploy/.env.example), `.env.example`)만 있고, 비밀 키가 섞여 들어가지 않았는지는 `scripts/check-secrets.sh`로 검사한다(CI에서도 돈다).

| 어디 | 이름 | 내용 |
|---|---|---|
| 서버 `/srv/chzzk/.env` | `DB_PASSWORD` | PostgreSQL 비밀번호(서버에서 무작위 생성) |
| 서버 `/srv/chzzk/.env` | `TOSS_CLIENT_KEY`, `TOSS_SECRET_KEY` | 토스페이먼츠 테스트 키 |
| GitHub Secrets | `DEPLOY_SSH_KEY`, `DEPLOY_HOST`, `DEPLOY_KNOWN_HOSTS` | 서버 배포용 SSH 키, 서버 주소, 호스트 키 |
| GitHub Secrets | `APPLE_CERTIFICATE_P12_BASE64`, `APPLE_CERTIFICATE_PASSWORD` | 맥 앱 Developer ID Application 인증서와 암호 |
| GitHub Secrets | `APPLE_TEAM_ID`, `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`, `APPLE_API_KEY_P8_BASE64` | Apple 팀 ID, App Store Connect API 키(공증·TestFlight) |
| GitHub Secrets | `APPLE_DISTRIBUTION_P12_BASE64`, `APPLE_DISTRIBUTION_P12_PASSWORD` | iOS 앱 Apple Distribution 인증서와 암호 |
| GitHub(자동) | `GITHUB_TOKEN` | GHCR 이미지·Release 올리기. 따로 넣지 않는다. |
| 내 컴퓨터 | `~/.oci/`, `~/.ssh/chzzk_oci`, `~/.ssh/chzzk_deploy`, `~/.chzzk-apple/` | OCI API 키, 서버 관리용·배포용 SSH 키, Apple 인증서 원본 |

`.env`의 나머지 값(`PUBLIC_IP`, `DOMAIN`, `IMAGE_TAG`, `TESTFLIGHT_URL`)은 비밀이 아닌 설정이다.

### 앱 다운로드와 설치·실행

[다운로드 페이지](https://chzzk.haroobuzii.com/download)에서 OS에 맞는 파일을 받는다. 앱은 언제나 배포 서버(`https://chzzk.haroobuzii.com`)를 본다.

| OS | 지원 아키텍처 | 파일 |
|---|---|---|
| Windows 10 이상 | x64 | [chzzk-windows-x64.msi](https://github.com/haroobuzii/chzzk/releases/download/app-latest/chzzk-windows-x64.msi) |
| macOS 11 이상 | Apple Silicon(arm64) | [chzzk-macos-arm64.dmg](https://github.com/haroobuzii/chzzk/releases/download/app-latest/chzzk-macos-arm64.dmg) |
| macOS 11 이상 | Intel(x64) | [chzzk-macos-x64.dmg](https://github.com/haroobuzii/chzzk/releases/download/app-latest/chzzk-macos-x64.dmg) |
| iOS 15 이상 (iPhone) | arm64 | TestFlight 공개 링크 <https://testflight.apple.com/join/8cMkaXQq> (2026-12-02 베타 앱 심사 통과, 다운로드 페이지에도 있다) |

**Windows**

1. `chzzk-windows-x64.msi`를 내려받아 연다.
2. 서명하지 않은 설치 파일이라 "Windows의 PC 보호"(SmartScreen) 창이 뜬다. **추가 정보 → 실행**을 누른다.
3. 설치 화면에는 이름이 **Chzzk**로 나온다(기본 설치 프로그램 템플릿이 한글 이름을 받지 못한다). 설치가 끝나면 시작 메뉴에서 실행한다. 창 제목은 **녹화방송**이다.

**macOS**

1. 내 맥의 칩(Apple 메뉴 → 이 Mac에 관하여 → 칩)에 맞는 `.dmg`를 내려받아 연다.
2. **녹화방송**을 **응용 프로그램** 폴더로 끌어 놓고, 응용 프로그램 폴더에서 연다.
3. 처음 열 때 "인터넷에서 다운로드한 앱입니다" 확인 창이 한 번 뜨면 **열기**를 누른다. Developer ID로 서명·공증한 앱이라 다른 경고는 나오지 않는다.

**iOS (iPhone)**

1. App Store에서 **TestFlight** 앱을 설치한다.
2. 아이폰에서 TestFlight 공개 링크를 열고 **수락 → 설치**를 누른다.
3. 홈 화면의 **녹화방송**을 연다.

**설치 뒤 확인할 것(모든 OS)**

1. 앱을 열면 방송 목록이 나온다. 웹 https://chzzk.haroobuzii.com 의 목록과 같다.
2. 녹화 방송을 누르면 앱 안에서 영상이 재생되고, 재생 막대로 건너뛸 수 있다.
3. 방송 중인 라이브 방송을 누르면 앱 안에서 시청한다. 웹뷰가 WebRTC를 지원하지 않으면 "웹에서 시청하기" 버튼이 나온다.
4. "웹에서 열기"를 누르면 기본 브라우저에서 같은 방송 페이지가 열린다(로그인·댓글·후원은 거기서).
5. 인터넷이 끊겼거나 서버에 닿지 않으면 "서버에 연결할 수 없어요"와 "다시 시도"가 나온다.

### 테스트한 OS·아키텍처와 결과

| 대상 | 받은 곳·방법 | 확인한 것 | 결과 |
|---|---|---|---|
| 웹, 휴대폰 LTE(외부 네트워크) | https://chzzk.haroobuzii.com | HTTPS 자물쇠, 가입·로그인, 녹화 업로드·재생, 라이브 송출(같은 와이파이 아님)·시청, 댓글, 테스트 후원 | 됨 (2026-11-23) |
| 배포 서버 | `curl` | `/healthz` 200, `http://` → 308, `sudo reboot` 뒤 서비스 자동 시작과 데이터 유지 | 됨 (2026-11-23) |
| macOS 15, Apple Silicon(arm64) | `/download` → `chzzk-macos-arm64.dmg` (`app-latest`, 2026-11-30 빌드) | dmg → 응용 프로그램 → 실행 | 경고 없이 열리고 정상 동작. `spctl`로 dmg와 앱 모두 `accepted`(`Notarized Developer ID`), `stapler validate` 통과 |
| macOS, Intel(x64) | `chzzk-macos-x64.dmg` | 기기가 없어 실행은 못 했다 | CI에서 서명·공증·`spctl` 확인 통과 |
| Windows x64 | `/download` → `chzzk-windows-x64.msi` | 설치·실행, 목록, 재생 | 사용자 확인(2026-11-30): 정상 동작 |
| iPhone (iOS) | TestFlight 빌드 4 (내부 테스트 그룹) | 설치·실행, 목록, 방송 상세 | 목록이 화면 폭에 맞고, 상세에서 녹화 재생 버튼·"웹에서 열기"·"목록으로"가 보인다 |
| macOS 15 앱의 라이브 시청 | 로컬 서버를 가리킨 개발 빌드(2026-11-23) | WKWebView에서 WHEP 시청, 방송 종료 반영, WebRTC가 없을 때 안내 | 됨. 640x360 영상이 재생되고, 종료 5초 안에 "방송이 종료되었습니다", WebRTC를 지우면 "웹에서 시청하기"가 보였다 |

- 2026-11-23 첫 맥 빌드는 Apple 서명 전이라 ad-hoc 서명이었고, macOS 15에서 "그래도 열기"를 거쳐야 열렸다. 2026-11-30 서명·공증 Secrets를 넣고 다시 빌드한 뒤로는 경고 없이 열린다.
- iOS 빌드 2·3은 데스크톱용 창 크기가 iOS에도 적용돼 화면이 잘렸다. 창 크기를 데스크톱에서만 정하고 viewport·safe-area를 맞춘 빌드 4에서 고쳤다.

### 리소스 정리

과제가 끝난 뒤 비용이 생기지 않게 하려면 아래 순서로 지운다.

1. **OCI** (콘솔 또는 OCI CLI)
   1. 컴퓨트 → 인스턴스 → `chzzk` → **종료(Terminate)**, "부트 볼륨 영구 삭제"를 고른다. 영상과 DB도 함께 지워진다.
   2. 네트워킹 → 가상 클라우드 네트워크 → `chzzk-vcn` → **삭제**(서브넷, 인터넷 게이트웨이, 경로·보안 목록을 함께 지운다).
   3. 청구 및 비용 관리 → 예산 → $1 예산을 지운다(마지막에 지우면 그 사이 청구도 알림을 받는다).
   4. 내 프로필 → API 키에서 이 컴퓨터의 API 키를 지우고, 내 컴퓨터의 `~/.oci/`를 지운다.
2. **Cloudflare**: `haroobuzii.com` → DNS → `chzzk` A 레코드를 지운다. 도메인을 더 쓰지 않으면 Registrar에서 자동 갱신을 끈다(등록비는 환불되지 않는다).
3. **GitHub**
   - Release와 태그: `gh release delete app-latest --cleanup-tag`
   - GHCR 패키지: 프로필 → Packages → `chzzk` → Package settings → **Delete this package**
   - Secrets: `gh secret delete <이름>` (위 "비밀 값 위치"의 GitHub Secrets 전부)
4. **Apple**
   - developer.apple.com → Certificates에서 Developer ID Application, Apple Distribution 인증서를 **Revoke**하고, Profiles에서 `com.haroobuzii.chzzk` App Store 프로필을 지운다.
   - App Store Connect → 사용자 및 액세스 → 통합 → App Store Connect API에서 키를 **폐기**한다.
   - App Store Connect → 앱 "녹화방송" → TestFlight에서 테스트를 멈춘다. 개발자 프로그램을 더 쓰지 않으면 멤버십 자동 갱신을 끈다.
5. **내 컴퓨터**: `~/.ssh/chzzk_oci*`, `~/.ssh/chzzk_deploy*`, `~/.chzzk-apple/`을 지운다.

## 4단계 구현 범위

> **테스트 결제다. 실제로 돈이 나가지 않는다.** 서버는 토스페이먼츠의 테스트 키(`test_`로 시작)로만 켜진다. 라이브 키(`live_`)를 넣으면 이유를 알려 주고 켜지지 않는다. 테스트 모드에서는 결제창에 진짜 카드 정보를 넣어 결제가 승인되어도 카드에서 돈이 빠져나가지 않는다. 후원 칸과 결과 화면에도 언제나 "테스트 결제 · 실제로 돈이 나가지 않아요"가 보인다.

| 기능 | 내용 |
|---|---|
| 후원 칸 | 녹화 방송과 라이브 방송의 상세 화면에 "후원" 칸이 있다. 합계("총 35,000원 · 7건")와 내역(후원자 아이디, 금액, 메시지, 시각)이 최신순으로 보인다. 확정된 후원만 보이고, 결제 대기·실패·취소·만료된 주문서는 보이지 않는다. 비로그인도 볼 수 있다. |
| 후원하기 | 다른 사람의 방송에서 1,000원·5,000원·10,000원·50,000원 버튼으로 고르거나 직접 입력하고(1,000~500,000원, 100원 단위), 응원 메시지(100자까지, 쓰지 않아도 됨)를 적어 "후원하기"를 누른다. 규칙에 맞지 않으면 결제창이 열리기 전에 이유가 나온다. |
| 결제창 | 토스페이먼츠 카드 결제창이 열린다. 결제창에 받는 방송자와 금액이 보인다. 그 창 안에서 카드나 간편결제를 고른다. |
| 결과 화면 | 결제를 마치면 `/donations/success`에서 "후원이 완료되었습니다"와 금액·방송이, 실패하면 `/donations/fail`에서 이유가 나온다. 결제창을 닫으면 "결제를 취소했습니다"가 나온다. 둘 다 방송으로 돌아가는 링크가 있다. 새로고침하거나 뒤로 갔다 와도 후원은 한 번만 쌓인다. |
| 후원할 수 없는 곳 | 로그인 전에는 "로그인하고 후원하기"가 보인다(누르면 로그인 뒤 이 방송으로 돌아온다). 내 방송과 소유자 없는 1·2단계 방송에는 후원 입력이 없고, 요청을 직접 보내도 서버가 400으로 거절한다. |
| 라이브 방송 중 갱신 | 방송 중인 라이브 방송에서는 후원 합계와 내역이 5초마다 저절로 새로 고쳐진다. |
| 만료 | 결제창을 연 채 30분이 지난 주문서는 서버가 1분마다 만료로 정리한다. 그 뒤에 돌아오면 "시간이 지나 결제가 취소되었어요"가 나온다. 단 토스가 승인을 마친 결제는 돈이 이미 나갔으므로, 만료·실패·취소된 주문서라도 승인 통지로 확인되면 확정된다. |
| 토스 키가 없을 때 | `.env`에 토스 키가 없어도 서버는 켜지고 1~3단계 기능은 그대로다. 후원 칸에는 "후원 기능을 쓰려면 토스 테스트 키가 필요해요"가 보인다. |
| 서버 재시작 | 주문서와 확정된 후원은 DB에 있어 서버를 다시 켜도 그대로다. 방송을 지워도 그 방송의 주문서는 돈과 관련된 기록이라 지우지 않고 남긴다(지운 방송의 후원은 어디에도 보이지 않는다). |

### 후원 흐름과 승인 확인

설계 배경은 [ADR 0007](docs/adr/0007-donations-via-toss-test-mode.md)에 있다. 핵심은 "화면이나 통지가 성공이라고 해도 믿지 않고, 서버가 토스에 직접 확인한 주문서만 확정한다"이다.

```
후원자 브라우저                 우리 서버                                  토스페이먼츠 (테스트 모드)
 "후원하기" ── 금액·메시지 ──► ① 주문서를 만든다
                               (주문 번호, 금액, 방송, 받는 사람=소유자, 후원자, 상태=결제 대기)
            ◄── 주문 번호·금액·클라이언트 키
 ② 결제창을 연다 ─────────────────────────────────────────────────────► 카드 정보 입력, 인증
            ◄──────────────────── /donations/success?paymentKey&orderId&amount ──┘
 ③ 결과 화면이 돌아온 값을 보냄 ► 승인 확인
                               1. 주문서가 결제 대기인가 (이미 확정이면 그 결과를 그대로 준다)
                               2. 30분이 지났으면 만료
                               3. 돌아온 금액 = 주문서 금액인가 (다르면 토스를 부르지 않고 실패)
                               4. 비밀 키로 승인 API 호출 ─────────────► POST /v1/payments/confirm
                               5. 응답의 상태 DONE, 금액, 주문 번호가 ◄── 결제 정보
                                  주문서와 같을 때만 ④ 확정
                                                                  ◄── 승인 통지(웹훅): 결제 키만 읽고
                                                                       GET /v1/payments/{결제 키}로 다시 조회해
                                                                       같은 승인 확인에 넘긴다
```

- **금액과 받는 사람은 서버가 정한다.** 기준은 언제나 서버가 처음 적은 주문서다. 돌아온 주소의 `amount`를 바꾸면 3번에서 실패(`amount_mismatch`)가 되고 토스에는 승인을 요청하지도 않는다.
- **비밀 키는 서버에만 있다.** 브라우저에는 원래 공개해도 되는 클라이언트 키만 간다. 승인 API는 비밀 키로 Basic 인증을 하고, `Idempotency-Key`로 주문 번호를 붙여 같은 승인을 두 번 요청해도 토스가 첫 결과를 다시 준다.
- **승인 요청이 오류여도 바로 실패로 보지 않는다.** "이미 처리된 결제" 같은 오류일 수 있으므로 주문 번호로 토스에 다시 조회해 실제 상태로 판단한다. 토스에 닿지 않으면 주문서를 결제 대기로 두고 "잠시 뒤 새로고침해 주세요"를 보여 준다.
- **한 번만 확정된다.** 주문서 상태는 "결제 대기일 때만 바꾼다"는 조건이 붙은 UPDATE 한 번으로 바꾼다. 결과 화면 새로고침, 같은 승인 통지 여러 번, 결과 화면과 승인 통지가 동시에 와도 이기는 것은 하나뿐이다. DB에도 주문 번호와 결제 키(`payment_key`)에 고유 제약이 있어 "결제 한 건 = 후원 한 건"을 한 번 더 막는다.
- **승인 통지는 내용을 믿지 않는다.** 누구나 그럴듯한 통지를 꾸며 보낼 수 있으므로 본문에서는 결제 키만 읽고, 비밀 키로 토스에 다시 조회한 결과로만 판단한다. 그래서 웹훅 서명 검증은 하지 않는다. 토스가 10초 안에 200을 받지 못하면 다시 보내므로, 모르는 결제나 틀린 본문에도 언제나 빨리 200을 준다.
- **결제 회사와 이야기하는 코드는 한 곳에 있다.** 토스와 주고받는 코드(승인, 조회, 테스트 헤더)는 `src/donations/toss/`에만 있고, 나머지는 "이 주문 번호·금액으로 승인됐다/안 됐다/아직 모른다"는 결과만 다룬다. 자동 테스트는 이 경계에 가짜 토스 서버를 끼운다.

### 4단계 범위 밖과 한계

- **실제 결제를 하지 않는다.** 라이브 키, 사업자 등록·전자결제 계약은 하지 않는다. 서버 배포는 6단계에서 했고, 배포 서버에서도 토스는 테스트 모드다.
- 환불(결제 취소 API), 부분 취소. 테스트 결제는 토스 개발자센터의 테스트 결제내역에서 취소할 수 있지만, 그래도 우리 서비스의 후원은 그대로 남는다.
- 정산, 방송자 수익 화면, 출금
- 카드 결제창 밖의 결제 수단(계좌이체, 휴대폰, 가상계좌) 버튼. 계좌이체는 테스트에도 공동인증서가 필요하고, 가상계좌는 입금 대기 상태가 따로 생긴다. 결제 회사와 이야기하는 코드를 한 곳에 모아 두어 나중에 더할 수 있다.
- 토스 결제위젯(주문서형). 전자결제 계약 뒤에 받는 키가 필요하고, 주문 번호로 결제를 조회할 수 없다([ADR 0007](docs/adr/0007-donations-via-toss-test-mode.md)).
- 웹훅 서명 검증. 통지 내용을 쓰지 않고 토스에 다시 조회하므로 필요 없다.
- 후원 순위, 후원 알림 팝업·음성, 후원 목표, 후원 메시지 지우기
- 토스 테스트 환경은 API마다 분당 100건으로 제한된다. 자동 테스트는 가짜 토스 서버를 쓰므로 영향이 없다.

## 3단계 구현 범위

| 기능 | 내용 |
|---|---|
| 회원가입 (`/signup`) | 아이디와 비밀번호로 가입한다. 아이디는 2~20자의 한글·영문·숫자·밑줄이고, 영문 대소문자만 다른 아이디(`Haroo`와 `haroo`)는 같은 아이디로 본다. 비밀번호는 8~128자다(아주 긴 비밀번호로 해시 계산에 서버가 묶이지 않게 최대를 둔다). 어기면 한국어 이유가 나오고, 이미 쓰는 아이디면 "이미 쓰는 아이디예요"가 나온다. 가입이 끝나면 바로 로그인된다. |
| 로그인 (`/login`) | 아이디와 비밀번호로 로그인한다. 실패하면 아이디가 없든 비밀번호가 틀리든 같은 문구 "아이디 또는 비밀번호가 맞지 않아요"가 나온다. 로그인은 7일 동안 유지된다. |
| 머리글 | 로그인 전에는 "로그인" 버튼, 로그인 뒤에는 "아이디님"과 "로그아웃" 버튼이 보인다. "라이브 시작"과 "녹화 올리기"는 그대로 있다. |
| 로그인 뒤 돌아가기 | 로그인이 필요한 화면(`/new`, `/live/new`)에 로그인 없이 들어가면 `/login?next=<원래 주소>`로 보내지고, 로그인하면 원래 화면으로 돌아간다. `next`는 이 서비스 안의 주소(`/`로 시작하고 `//`로 시작하지 않음)만 받고, 아니면 첫 화면으로 간다. |
| 소유자 | 녹화 방송을 등록하거나 라이브 방송을 시작한 사용자가 그 방송의 소유자다. 목록 카드와 상세 화면에 소유자 아이디가 보인다. 1·2단계에서 만든 방송은 "익명"(소유자 없음)이다. |
| 제목 수정 | 소유자의 상세 화면에만 "제목 수정"이 보인다. 그 자리에서 고치고 "저장"한다. 규칙은 등록 때와 같다(1~100자). 라이브 방송 중에도 고칠 수 있고, 시청 화면과 목록에 5초 안에 반영된다. |
| 삭제 | 소유자의 상세 화면에만 "삭제"가 보인다. "정말 삭제할까요?" 확인 뒤 방송 정보, 영상 파일, 그 방송의 댓글을 모두 지운다. 방송 중인 라이브 방송이면 송출을 끊은 뒤 지운다. 지운 방송의 주소는 "방송을 찾을 수 없습니다"(404)가 되고, 보고 있던 시청자에게도 몇 초 안에 그렇게 나온다. |
| 송출과 종료 | 송출 연결과 종료는 로그인한 소유자만 할 수 있다(2단계의 송출 키를 대신함). 송출 화면을 닫아 버렸어도 소유자는 상세 화면의 "방송 종료"로 방송을 끝낼 수 있다. |
| 댓글 | 녹화 방송과 라이브 방송 상세 화면 아래에 댓글 칸이 있다. 댓글은 누구나 읽고, 오래된 순으로 작성자 아이디와 쓴 시각(한국 시간)이 보인다. 로그인한 사용자만 1~300자 댓글을 쓴다(앞뒤 공백은 지움). 내 댓글에만 "삭제"가 붙는다. 수정은 없다. 로그인하지 않았으면 입력 칸 대신 "로그인하고 댓글을 남겨 보세요"와 로그인 링크가 보인다. |
| 댓글 갱신 | 방송 중인 라이브 방송에서는 댓글이 3초마다 저절로 새로 고쳐진다. 종료된 라이브 방송에도 댓글을 남길 수 있다. |
| 서버에서 권한 검사 | 화면에서 버튼을 숨기는 것과 별개로, 모든 권한 검사는 서버가 요청마다 한다. 화면을 거치지 않고 요청을 직접 보내도 비로그인은 401, 권한 없는 사용자는 403으로 거절되고 방송·댓글은 그대로다. 아래 "화면을 거치지 않는 요청으로 확인"에 `curl` 예시가 있다. |
| 서버 재시작 | 사용자, 로그인, 방송 소유, 댓글은 DB에 있어 서버를 다시 켜도 그대로다. |

### 공개 범위 (4단계 후원 포함)

| 할 수 있는 일 | 비로그인 | 로그인한 사용자 | 방송 소유자 | 댓글 작성자 |
|---|---|---|---|---|
| 방송 목록 보기, 녹화 방송 재생, 라이브 방송 시청 | O | O | O | O |
| 댓글 읽기 | O | O | O | O |
| 녹화 방송 등록, 라이브 방송 시작 | X (401) | O | O | O |
| 댓글 쓰기 | X (401) | O | O | O |
| 방송 제목 수정, 방송 삭제 | X (401) | X (403) | O (자기 방송만) | - |
| 라이브 방송 송출 연결, 방송 종료 | X (401) | X (403) | O (자기 방송만) | - |
| 댓글 삭제 | X (401) | X (403) | X (403, 남의 댓글은 소유자도 못 지움) | O (자기 댓글만) |
| 후원 합계·내역 보기 (4단계) | O | O | O | O |
| 후원하기 (4단계) | X (401) | O (소유자가 있는 남의 방송) | X (400, 자기 방송에는 못 함) | - |
| 결제 실패·취소 보고 (4단계, 결과 화면이 부름) | X (401) | O (자기 주문서만 바뀜) | - | - |

- 괄호 안 숫자는 화면을 거치지 않고 요청을 보냈을 때 서버가 돌려주는 상태 코드다. 401은 "로그인이 필요해요"(`login_required`), 403은 "권한이 없어요"(`forbidden`)다.
- 소유자가 없는 1·2단계 방송("익명")은 누구도 수정·삭제할 수 없다(로그인했으면 403). 후원도 받을 수 없다(400, `no_owner`).
- 결제 뒤의 승인 확인(`/api/donations/confirm`)은 로그인을 요구하지 않는다. 결제창에 다녀오는 사이 로그인이 끊겨도 이미 한 결제는 확정되어야 하기 때문이다. 대신 서버가 주문서와 토스에 직접 확인하므로, 남이 부르거나 값을 바꿔 불러도 후원이 새로 생기거나 금액이 바뀌지 않는다.
- 화면도 같은 규칙을 따른다. 남의 방송 상세 화면에는 "제목 수정"·"삭제"·"방송 종료" 버튼이 없고, 남의 댓글에는 "삭제"가 없다.

### 로그인 방식

로그인은 서버 세션과 쿠키로 유지한다([ADR 0006](docs/adr/0006-server-sessions-in-cookies.md)).

- 로그인하면 서버가 긴 무작위 세션 값을 만들어 `chzzk_session` 쿠키로 준다. DB에는 그 값의 해시와 사용자, 만료 시각만 저장한다.
- 쿠키에는 `HttpOnly`(자바스크립트가 읽지 못함), `SameSite=Lax`(다른 사이트에서 보낸 POST에 실리지 않음), `Path=/`, `Max-Age=604800`(7일)이 붙는다. HTTPS(터널 주소)로 들어왔으면 `Secure`도 붙는다.
- 로그아웃하면 DB의 세션을 지우므로, 그 쿠키는 그 즉시 무효가 된다. 7일이 지난 세션도 로그인으로 치지 않는다.
- 비밀번호는 원문을 저장하지 않고 Argon2 해시로만 저장한다.
- 상태를 바꾸는 요청(POST·PATCH·DELETE)은 다른 사이트에서 온 것이면 403으로 거절한다(CSRF 막기). 브라우저가 붙이는 `Sec-Fetch-Site`가 있으면 `same-origin`일 때만 받고, 없으면 `Origin`을 요청 주소와 비교한다. 둘 다 없는 요청(`curl`, 테스트)은 쿠키 규칙만 따른다.
- 휴대폰(터널의 `https://…trycloudflare.com` 주소)과 컴퓨터(`http://localhost:8080`)는 주소가 달라 쿠키가 따로 생긴다. 같은 사람이 두 곳에서 쓰려면 각각 로그인해야 한다.

### 3단계 범위 밖과 한계

- **로그인 시도 횟수 제한이 없다.** 같은 아이디로 비밀번호를 계속 바꿔 넣어 보는 공격(무차별 대입)을 막지 않는다. 실제 서비스라면 시도 횟수 제한이나 지연을 더해야 한다.
- 이메일, 이메일 인증, 비밀번호 찾기·바꾸기, 회원 탈퇴, 프로필(사진·소개)
- 소셜 로그인, 2단계 인증
- 댓글 수정, 답글, 좋아요, 신고, 방송 소유자가 남의 댓글을 지우는 관리 기능
- 관리자 역할, 방송 공개·비공개 설정, "내 방송" 모아 보기 화면
- 녹화 방송의 영상 바꾸기(수정은 제목만), 라이브 다시 보기
- 실시간 알림 장치(WebSocket). 댓글과 방송 상태는 주기적으로 다시 묻는다.
- 실제 서버 배포. 후원(과제의 도네이션)은 4단계에서 구현했다.

## 2단계 구현 범위 (3단계에서 일부 바뀜)

3단계부터 라이브 방송을 시작하려면 로그인해야 하고, 송출 키 대신 로그인한 소유자인지로 송출과 종료를 지킨다. 나머지 동작은 그대로다.

| 기능 | 내용 |
|---|---|
| 머리글 | "라이브 시작"(`/live/new`)과 "녹화 올리기"(`/new`) 두 버튼. 휴대폰 폭에서도 한 줄에 놓인다. |
| 송출 화면 (`/live/new`) | 제목을 넣고, 카메라 미리보기(기본 후면 카메라, 미리보기 소리는 꺼 둠)를 본 뒤 "방송 시작"을 누른다. 연결 중에는 "연결하는 중…"이 보이고 버튼이 잠긴다. 송출이 시작되면 빨간 LIVE 표시와 시청 주소(복사 버튼)가 나온다. |
| 카메라 전환 | 방송 전과 방송 중 모두 전면·후면 카메라를 바꿀 수 있다. 방송 중에는 연결을 끊지 않고 보내는 영상만 바꿔 끼운다. |
| 송출 종료 | "방송 종료"를 누르면 송출이 멈추고, 방송 상태가 종료가 되고, 카메라와 마이크가 꺼진다. |
| 자동 종료 | 송출 화면을 닫거나, 와이파이가 끊기거나, 화면이 잠겨 영상이 끊기면 서버가 몇 초 안에 알아채 방송을 종료로 바꾼다. 송출 화면을 떠날 때도 종료 요청을 한 번 보낸다. |
| 화면 꺼짐 막기 | 송출 중에는 화면이 저절로 꺼지지 않게 한다(Screen Wake Lock). 지원하지 않는 브라우저에서는 "송출 중에는 화면을 켜 두세요"를 보여 준다. |
| 안내 문구 | 카메라·마이크 권한 거절, HTTPS가 아닌 주소, 카메라 없음·사용 중, 송출 연결 실패(같은 와이파이인지 확인하라는 안내 포함. 배포 서버에서는 같은 와이파이가 아니어도 된다)를 각각 한국어로 알려 준다. |
| 송출·종료 보호 | 다른 사람이 내 방송을 끄거나 다른 영상을 끼워 보내지 못하게 한다. 2단계에서는 시작한 화면만 받는 송출 키로 지켰고, 3단계에서는 송출 키를 없애고 로그인한 소유자만 송출 연결과 종료를 하게 바꿨다([ADR 0005](docs/adr/0005-stream-key-instead-of-login.md)). |
| 방송 상태 | 준비 → 방송 중 → 종료 순서로만 바뀌고 되돌아가지 않는다. 시작했지만 30초 안에 영상이 들어오지 않은 방송은 버려지며 화면 어디에도 보이지 않는다. |
| 목록 (`/`) | 방송 중인 방송이 있으면 맨 위에 "지금 라이브" 칸이 나온다. 그 아래 녹화·라이브 방송이 함께 최신순으로 나온다. 카드마다 녹화 / 빨간 LIVE / 종료 표시가 붙는다. 5초마다 저절로 갱신된다. |
| 시청 (`/broadcasts/번호`) | 녹화 방송과 같은 주소 모양이다. 방송 중이면 실시간 영상이 소리 꺼진 채 자동 재생되고, "소리 켜기" 버튼으로 소리를 켠다. 방송이 끝나면 몇 초 안에 "방송이 종료되었습니다"가 나온다. |
| 종료된 라이브 방송 | 제목, 시작 시각, 방송한 시간(예: 12분 34초)을 보여 준다. 다시 볼 수는 없다. 준비 중이거나 버려진 방송 주소는 "방송을 찾을 수 없습니다"(404)다. |
| 서버 재시작 | 라이브 방송 기록(제목, 상태, 시작·종료 시각)은 DB에 남는다. 서버가 꺼진 동안 끝난 방송은 서버가 켜질 때 바로 종료로 바뀐다. |

### 2단계 범위 밖

- 로그인·인가, 방송 소유자(3단계에서 구현). 2단계의 송출 키는 로그인이 아니라 방송 하나에만 쓰는 열쇠였다.
- 댓글(3단계에서 구현), 후원(4단계에서 구현)
- 라이브 다시 보기(녹화 저장), 썸네일, 시청자 수, 채팅
- LTE·5G 등 컴퓨터와 다른 네트워크에서의 송출, TURN 서버. 내 컴퓨터에서 실행할 때는 휴대폰과 컴퓨터가 같은 와이파이에 있어야 한다([ADR 0004](docs/adr/0004-live-via-mediamtx-webrtc.md)). 6단계의 배포 서버는 공인 IP가 있어 같은 와이파이가 아니어도(LTE·5G도) 송출된다.
- 화질 선택, 송출 중 제목 바꾸기, 방송 수정·삭제([ADR 0002](docs/adr/0002-no-edit-or-delete-without-auth.md)). 제목 수정(방송 중에도)과 삭제는 3단계에서 소유자에게 열었다.
- 실제 서버 배포. 내 컴퓨터와 Cloudflare 무료 터널까지만 한다(6단계에서 배포했다).
- 실시간 알림 장치(WebSocket 등). 목록과 시청 화면은 5초마다 서버에 다시 묻는다.

## 1단계 구현 범위 (그대로 유지)

| 기능 | 내용 |
|---|---|
| 방송 등록 | `/new`에서 제목과 MP4 파일을 골라 등록한다. 업로드 진행률(%)이 보이고, 업로드 중에는 버튼이 잠긴다. 등록이 끝나면 새 방송의 상세 화면으로 간다. |
| 등록 규칙 | 제목은 앞뒤 공백을 지운 뒤 1~100자(문자 수)이고, 같은 제목도 된다. 파일은 확장자 `.mp4`와 파일 앞부분의 `ftyp` 표시로 MP4인지 본다. 최대 크기는 2 GiB(설정 가능)다. 어기면 한국어 이유를 보여 준다. |
| 원자적 등록 | 업로드가 끝까지 성공해야만 방송이 생긴다. 거절되거나 중간에 끊긴 등록은 방송 정보도, 영상 파일도 남기지 않는다. |
| 방송 목록 (`/`) | 최신 등록순 카드 격자. 카드에는 썸네일 자리(회색 칸), 제목, 등록 시각(한국 시간)이 있다. 방송이 없으면 "아직 방송이 없습니다"와 등록 버튼을 보여 준다. |
| 상세 화면 (`/broadcasts/번호`) | 영상 재생기, 제목, 등록 시각, 목록으로 돌아가는 링크. 영상은 원본 그대로 Range 요청으로 받으므로 끝까지 내려받지 않고 건너뛸 수 있다. |
| 없는 방송 | 없는 번호, `0`, `01`, `abc` 같은 주소나 정해지지 않은 주소는 404와 "방송을 찾을 수 없습니다"를 보여 준다. |
| 영속 저장 | 방송 정보는 PostgreSQL에, 영상은 보관 폴더(`DATA_DIR`)에 저장한다. 서버를 다시 켜도 그대로 조회된다. |
| 로그인 | 1단계에서는 로그인 없이 썼다. 3단계부터 조회는 그대로 누구나 하고, 등록은 로그인한 사용자만 한다(로그인 없이 보내면 401). |

라이브 방송의 제목 규칙도 녹화 방송과 같다. 1단계에서 저장한 방송은 2단계로 바꾼 뒤 녹화 방송으로 그대로 조회된다.

### 1단계 범위 밖

- 인증·인가, 방송 소유자, 방송 수정·삭제 (3단계에서 구현). 인증이 없는데 수정·삭제를 열면 누구나 남의 방송을 바꿀 수 있어서 만들지 않았다([ADR 0002](docs/adr/0002-no-edit-or-delete-without-auth.md)).
- 라이브 송출 (2단계에서 구현), 댓글 (3단계에서 구현), 후원 (4단계에서 구현)
- 영상 변환(HLS 등)·화질 선택·코덱 검사([ADR 0001](docs/adr/0001-serve-original-mp4.md)), 썸네일 생성, 재생 시간 표시
- 목록 페이지네이션·검색, 업로드 이어 올리기, 도배 방지
- 실제 서버 배포와 HTTPS. 1단계는 내 컴퓨터에서 실행한다(6단계에서 배포했다).

## 구성

### 1단계: 녹화 방송

```
브라우저 ──► Dioxus fullstack 서버 (Rust, 크레이트 하나)
              ├─ 화면: 목록 / 상세 / 등록 (서버에서 그린 뒤 WASM이 이어받음)
              ├─ 서버 함수: GET /api/broadcasts/list, GET /api/broadcasts/info?id=번호
              ├─ axum 라우트: POST /api/broadcasts (multipart 등록)
              │               GET  /api/broadcasts/{번호}/video (Range 지원 영상 전송)
              ├─► PostgreSQL: broadcasts 표 (방송 번호, 제목, 영상 키, 등록 시각)
              └─► 보관 폴더(DATA_DIR): videos/<번호>.mp4
```

### 2단계: 라이브 방송

휴대폰은 WebRTC로 미디어 서버 [MediaMTX](https://github.com/bluenviron/mediamtx)에 영상을 보내고(WHIP), 시청자는 MediaMTX에서 받는다(WHEP). 우리 서버는 라이브 방송의 정보, 방송 상태, 송출 권한(3단계부터 소유자 확인)만 관리하고 영상은 다루지 않는다([ADR 0004](docs/adr/0004-live-via-mediamtx-webrtc.md)).

```
                         ┌──────────────────────── 내 컴퓨터 ─────────────────────────┐
 휴대폰 (송출)            │                                                             │
  화면·연결 요청 ─HTTPS─► Cloudflare 터널 ─► 우리 서버 (localhost:8080)                │
                         │                    ├─ 소유자 확인 뒤 WHIP/WHEP 요청을 넘김 ─┐ │
 컴퓨터 브라우저 (시청)   │                    ├─ 상태 감시기: 2초마다 경로 목록 확인 ──┤ │
  http://localhost:8080 ─────────────────────►├─► PostgreSQL (localhost:5433)         │ │
                         │                    │                                      ▼ │
                         │                    │          MediaMTX (Docker)              │
                         │                    │           ├─ WHIP/WHEP: 127.0.0.1:8889 │
                         │                    │           ├─ 관리 API:  127.0.0.1:9997 │
  휴대폰 영상 ─────────── 같은 와이파이, UDP ─────────────►└─ 영상:     LAN_IP:8189/udp │
                         └────────────────────────────────────────────────────────────┘
```

- **터널**: 휴대폰 브라우저는 HTTPS 주소에서만 카메라를 쓰게 해 준다. 그래서 `cloudflared`로 `https://…trycloudflare.com` 주소를 만든다. 터널은 화면과 연결 요청만 나른다.
- **같은 와이파이**: 영상 자체는 터널을 지나지 않고, 휴대폰이 같은 와이파이 안의 컴퓨터(`LAN_IP`의 UDP 8189번)로 직접 보낸다. 그래서 휴대폰과 컴퓨터가 같은 와이파이에 있어야 한다. 손님용 와이파이처럼 기기끼리 막아 둔 망에서는 송출이 연결되지 않는다. 이것은 내 컴퓨터에서 실행할 때의 이야기다. 6단계의 배포 서버는 공인 IP로 영상을 받으므로 휴대폰이 어느 망에 있어도 된다(위 "6단계 구현 범위").
- **보안 경계**: MediaMTX의 HTTP 포트(8889, 9997)는 내 컴퓨터 안(127.0.0.1)에만 열린다. 휴대폰과 시청자는 반드시 우리 서버를 거쳐야 MediaMTX에 닿으므로, 송출 권한 확인(3단계부터 소유자 확인)을 건너뛸 수 없다.
- **상태 감시기**: 서버가 켜지면 2초마다 MediaMTX의 "지금 영상이 들어오는 경로"(`live/<방송 번호>`) 목록과 DB를 맞춘다. 영상이 들어오면 방송 중, 사라지면 종료, 준비로 30초가 지나면 버려짐이 된다.

라이브 방송에 쓰는 HTTP 라우트는 아래와 같다(3단계 기준). 실패 응답은 1단계와 같은 `{code, message}` JSON이다.

| 요청 | 하는 일 |
|---|---|
| `POST /api/live` | 로그인 필요. 제목(JSON `{title}`)을 받아 준비 상태의 라이브 방송을 만들고 201과 `{id}`(방송 번호)를 준다. 요청한 사용자가 소유자가 된다. 비로그인은 401. |
| `POST /api/live/{번호}/whip` (+ `/whip/{세션}`의 `PATCH`·`DELETE`) | 송출 연결. 로그인한 소유자일 때만 MediaMTX에 넘긴다. 비로그인 401, 다른 사용자 403. 준비가 아닌 방송은 409. |
| `POST /api/live/{번호}/whep` (+ 세션 `PATCH`·`DELETE`) | 시청 연결. 누구나 쓰며, 방송 중일 때만 넘긴다. |
| `POST /api/live/{번호}/end` | 소유자면 204와 함께 종료한다. 이미 종료된 방송도 204다. 비로그인 401, 다른 사용자 403. |

2단계에서는 `POST /api/live`가 `{id, key}`를 주고, 송출 연결과 종료에 `Authorization: Bearer <송출 키>`를 썼다. 3단계에서 송출 키를 없앴다.

### 3단계: 로그인·권한과 댓글

```
브라우저 ──(쿠키 chzzk_session)──► 우리 서버
                                  ├─ 현재 사용자 확인: 쿠키 → DB의 세션 → 비로그인 / 사용자
                                  ├─ 다른 사이트에서 온 상태 변경 요청 거절(CSRF)
                                  ├─ 권한 검사: 로그인 필요(401) / 권한 없음(403) / 소유자·작성자 확인
                                  └─► PostgreSQL: users, sessions, broadcasts(+소유자), comments
```

모든 권한 검사는 "현재 사용자 확인" 한 곳을 거친다. 화면은 같은 규칙으로 버튼을 보이거나 숨길 뿐이고, 허용·거절은 서버가 정한다.

| 요청 | 하는 일 |
|---|---|
| `POST /api/auth/signup` `{username, password}` | 가입. 201과 세션 쿠키, `{username}`. 규칙 위반 400, 이미 쓰는 아이디 409. |
| `POST /api/auth/login` `{username, password}` | 로그인. 200과 세션 쿠키. 실패는 401(`bad_credentials`). |
| `POST /api/auth/logout` | 204. 세션을 지우고 쿠키를 만료시킨다. 로그인하지 않았어도 204. |
| `GET /api/auth/me` | 200과 `{username}`, 로그인하지 않았으면 `{username: null}`. |
| `POST /api/broadcasts` | 녹화 방송 등록(1단계와 같음). 로그인 필요, 비로그인 401. |
| `PATCH /api/broadcasts/{번호}` `{title}` | 제목 수정. 소유자면 200. 비로그인 401, 다른 사용자·소유자 없는 방송 403, 제목 위반 400, 없는 방송 404. |
| `DELETE /api/broadcasts/{번호}` | 삭제. 소유자면 204. 권한 규칙은 제목 수정과 같다. |
| `GET /api/broadcasts/{번호}/comments` | 댓글 목록. 누구나. 오래된 순 `[{id, author, body, created_at, mine}]`. `mine`은 내가 쓴 댓글인지다. |
| `POST /api/broadcasts/{번호}/comments` `{body}` | 댓글 쓰기. 로그인 필요(401). 201과 그 댓글. 본문 위반 400, 없는 방송 404. |
| `DELETE /api/comments/{댓글 번호}` | 댓글 삭제. 작성자면 204, 다른 사용자 403, 비로그인 401, 없는 댓글 404. |

목록·상세 조회 결과에는 소유자 아이디(`owner`, 소유자 없으면 비어 있음)가 더해졌다.

### 4단계: 후원

```
후원자 브라우저 ──► 우리 서버 ─────────────────────────────► 토스페이먼츠 API (테스트 키)
  │  후원 칸, 결과 화면   ├─ 주문서 만들기, 승인 확인, 실패·취소 보고     승인 POST /v1/payments/confirm
  │                     ├─ 승인 통지 받기 ◄─────────────────────── 웹훅 (선택: 터널 주소를 등록했을 때)
  │                     ├─ 만료 정리: 1분마다 30분 지난 결제 대기 → 만료  조회 GET /v1/payments/{결제 키}
  │                     └─► PostgreSQL: donation_orders(주문서)           GET /v1/payments/orders/{주문 번호}
  └──► 토스 결제창 (js.tosspayments.com의 v2 SDK, 클라이언트 키만 씀)
```

후원에 쓰는 HTTP 라우트는 아래와 같다. 실패 응답은 1~3단계와 같은 `{code, message}` JSON이고, 401·403 규칙도 3단계와 같다.

| 요청 | 하는 일 |
|---|---|
| `GET /api/broadcasts/{번호}/donations` | 후원 합계와 내역. 누구나. `{total_amount, count, items: [{donor, amount, message, confirmed_at}], enabled}`. 확정된 후원만 최신순이다. `enabled`는 서버에 토스 키가 있어 후원할 수 있는지다. 없는 방송 404. |
| `POST /api/broadcasts/{번호}/donations` `{amount, message?}` | 주문서 만들기. 로그인 필요(401). 201과 `{order_id, amount, order_name, client_key}`. 소유자 없는 방송 400(`no_owner`), 내 방송 400(`own_broadcast`), 금액·메시지 위반 400, 없는 방송 404, 토스 키 없음 503(`donations_disabled`). |
| `POST /api/donations/confirm` `{payment_key, order_id, amount}` | 승인 확인. 결과 화면 `/donations/success`가 부른다. 로그인은 요구하지 않는다. 200과 `{status, broadcast_id, amount, code?, message?}`. `status`는 `confirmed`(확정)·`failed`(실패)·`canceled`(취소)·`expired`(만료)이고, 같은 요청을 다시 보내도 같은 결과다. 없는 주문서 404, 토스 결과를 아직 알 수 없으면 502(`payment_unknown`, 주문서는 결제 대기로 남는다). |
| `POST /api/donations/fail` `{order_id?, code, message?}` | 실패·취소 보고. 결과 화면 `/donations/fail`이 부른다. 로그인 필요(401). 로그인한 후원자 본인의 결제 대기 주문서만 바꾼다. 토스 취소 코드(`PAY_PROCESS_CANCELED`, `USER_CANCEL`)면 취소, 그 밖은 실패다. 주문 번호가 없거나 남의 주문서면 아무것도 바꾸지 않고 204. |
| `POST /api/payments/toss-webhook` | 승인 통지(토스가 부른다). 본문에서 결제 키만 읽고 토스에 다시 조회해 승인 확인에 넘긴다. 조회한 상태가 `DONE`이고 금액·주문 번호가 맞으면 확정, `CANCELED`·`ABORTED`·`EXPIRED`면 결제 대기 주문서를 취소·실패·만료로 바꾼다. 결과와 상관없이 언제나 200. 쿠키도 `Origin`도 없는 서버 간 요청이라 다른 사이트 요청 막기(CSRF)에 걸리지 않는다. |

화면 주소는 결과 화면 두 개가 더해졌다. 결제창이 돌려보내는 `/donations/success?paymentKey=…&orderId=…&amount=…`와 `/donations/fail?code=…&message=…&orderId=…`다. 화면은 주소의 값을 서버에 넘길 뿐이고, 보여 주는 결과는 서버 응답만 따른다.

### 파일 위치

| 위치 | 하는 일 |
|---|---|
| `src/main.rs` | 화면(목록, 상세, 등록, 404)과 서버 함수 |
| `src/routes.rs` | 등록 API(스트리밍 업로드, 검사, 원자적 저장)와 영상 전송 |
| `src/publisher.rs` | 송출 화면 `/live/new`(카메라, WHIP 송출, 카메라 전환, 화면 꺼짐 막기, 안내 문구) |
| `src/viewer.rs` | 라이브 시청 화면(WHEP 시청, 소리 켜기, 종료 안내) |
| `src/display.rs` | 카드 표시(녹화·LIVE·종료), 카드 시각, 방송한 시간 |
| `src/live/` | 라이브 방송 서버 쪽: 시작·종료와 WHIP 중계(`mod.rs`), 시청 중계(`watch.rs`), 저장소(`store.rs`), MediaMTX 연결(`mediamtx.rs`), 상태 감시기(`status_sync.rs`), 테스트용 가짜 MediaMTX(`fake_mediamtx.rs`) |
| `src/auth/` | 사용자와 로그인(3단계): 가입·로그인·로그아웃 API(`mod.rs`), 아이디·비밀번호 규칙(`rules.rs`), 사용자·세션 저장(`store.rs`), 현재 사용자 확인(`current_user.rs`), 다른 사이트 요청 막기(`origin.rs`), 테스트 손님(`personas.rs`) |
| `src/login.rs` | 로그인·회원가입 화면, 머리글의 로그인 상태 |
| `src/manage/` | 방송 관리(3단계): 제목 수정·삭제 API(`mod.rs`), 상세 화면의 소유자 버튼(`ui.rs`) |
| `src/comments/` | 댓글(3단계): API(`api.rs`), 본문 규칙(`rules.rs`), 저장(`store.rs`), 상세 화면의 댓글 칸(`section.rs`) |
| `src/donations/` | 후원(4단계): 주문서·승인 확인·실패 보고·내역 API(`api.rs`), 승인 확인(`confirm.rs`), 승인 통지(`webhook.rs`), 만료 정리(`expiry.rs`), 금액·메시지 규칙(`rules.rs`), 주문서 저장(`store.rs`), 결제 연결: 토스와 주고받는 코드는 여기에만(`toss.rs`), 상세 화면의 후원 칸(`panel.rs`), 결과 화면(`result.rs`), 테스트용 가짜 토스 서버(`fake_toss.rs`) |
| `src/refresh.rs` | 화면이 서버에 다시 묻는 간격(목록·시청 화면·후원 5초, 댓글 3초) |
| `src/title.rs` | 제목 규칙 |
| `src/number.rs` | 주소의 방송 번호 읽기 |
| `src/db.rs` | 방송 정보 저장과 조회 |
| `src/videos.rs` | 영상 보관(임시 파일, 최종 위치로 옮기기) |
| `src/config.rs`, `src/server.rs` | 환경 변수 읽기(토스 키 검사 포함), DB 접속, 라우터 조립, 상태 감시기와 후원 만료 정리 시작 |
| `migrations/` | 표 만들기 SQL. 서버가 켜질 때 자동으로 적용한다. 4단계의 주문서 표는 `20261122100000_donation_orders.sql`이다(금액 범위·100원 단위 `CHECK`, 주문 번호·결제 키 고유 제약). |
| `docker-compose.yml` | PostgreSQL과 MediaMTX. MediaMTX 설정도 이 파일의 `configs.mediamtx`에 있으며, WebRTC와 관리 API만 켠다. |
| `src/health.rs` | 상태 확인 `GET /healthz`(6단계) |
| `src/auth/app_cors.rs` | 앱 출처에만 공개 읽기·시청 연결 CORS를 여는 규칙(6단계) |
| `src/download.rs` | 다운로드 페이지 `/download`(6단계) |
| `src/app/` | 앱(6단계): 서버 연결 모듈(`deploy_server.rs`, 목록·단건 읽기, 영상·WHEP·웹 주소, 연결 실패 문구), 앱 시작과 화면(`screens.rs`, 서버 주소는 빌드할 때 `CHZZK_APP_SERVER_URL`로 정한다) |
| `Dockerfile` | 배포 서버용 앱 이미지(ARM64) |
| `deploy/compose.yml`, `deploy/.env.example` | 배포 서버의 Docker Compose(Caddy·앱·PostgreSQL·MediaMTX, Caddy·MediaMTX 설정 포함)와 서버 `.env` 자리표시자 |
| `deploy/oci/` | OCI 인프라 만들기 스크립트(`create-infra.sh`)와 첫 부팅 설정(`cloud-init.yaml`) |
| `.github/workflows/` | 검사(`ci.yml`), 서버 배포(`deploy.yml`), 데스크톱 앱 빌드·Release(`app-release.yml`), iOS TestFlight(`ios-testflight.yml`) |
| `scripts/` | 서버 배포(`deploy-server.sh`), 데스크톱 앱 묶기·서명(`bundle-app.sh`), iOS 앱 묶기·서명·업로드(`bundle-ios.sh`, `asc.py`), README 테스트 개수·비밀 키 검사 |
| `Dioxus.toml`, `ios/` | 앱 이름·번들 설정, iOS 아이콘 |

설계 결정은 [docs/adr/](docs/adr/), 용어는 [GLOSSARY.md](GLOSSARY.md)에 있다. 토스페이먼츠에 대해 조사한 사실(키 종류, 돌아오는 주소의 값, 승인 통지, 테스트 장치)은 [docs/toss-payments.md](docs/toss-payments.md)에 모았다. 배포·앱에 대해서는 서버 자동 배포 [docs/deploy.md](docs/deploy.md), 앱 빌드·서명·TestFlight [docs/desktop-release.md](docs/desktop-release.md), 조사 메모 [docs/deploy-notes.md](docs/deploy-notes.md)가 있다.

## 실행 방법

필요한 것: Rust(rustup. 버전은 `rust-toolchain.toml`에 고정되어 있어 처음 빌드할 때 자동으로 설치된다), [Dioxus CLI](https://dioxuslabs.com/learn/0.7/getting_started) 0.7, Docker, 라이브 송출을 해 볼 때는 `cloudflared`와 휴대폰

1. 환경 변수 파일을 만든다. 들어 있는 값은 로컬 개발용 예시다.

   ```bash
   cp .env.example .env
   ```

2. `.env`의 `LAN_IP`를 이 컴퓨터의 와이파이 IP로 바꾼다. 휴대폰이 영상을 보낼 주소다.

   ```bash
   # macOS
   ipconfig getifaddr en0
   ```

   - 위 명령이 아무것도 출력하지 않으면 `en1`로 해 본다. 시스템 설정 → Wi-Fi → 연결된 와이파이의 "세부사항"에서도 볼 수 있다.
   - Linux는 `hostname -I`, Windows는 `ipconfig`의 "IPv4 주소"를 본다.
   - 보통 `192.168.x.x`나 `10.x.x.x` 모양이다. 와이파이를 바꾸면 IP도 바뀔 수 있으니, 그때는 `.env`를 고치고 2번 단계를 다시 한다.

3. Docker로 PostgreSQL과 MediaMTX를 띄운다. 다른 프로젝트와 겹치지 않게 PostgreSQL은 호스트의 5433번 포트를 쓴다. `LAN_IP`가 비어 있으면 이 명령이 오류로 알려 준다.

   ```bash
   docker compose up -d
   docker compose ps   # db와 mediamtx 두 줄이 Up이면 된다
   ```

   `LAN_IP`를 바꾼 뒤에는 `docker compose up -d`를 다시 실행하면 MediaMTX가 새 값으로 다시 만들어진다.

4. 앱을 실행하고 브라우저에서 http://localhost:8080 을 연다. 표는 서버가 켜질 때 자동으로 만든다.

   ```bash
   dx serve --platform web
   ```

   8080번 포트를 다른 프로그램이 쓰고 있으면 `--port`로 바꾼다. 이때는 아래 주소와 터널 명령의 8080도 같은 번호로 바꿔 읽는다.

   ```bash
   dx serve --platform web --port 8090
   ```

5. (라이브 송출을 해 볼 때) 다른 터미널에서 Cloudflare 터널을 연다. 자세한 내용은 아래 "휴대폰 접속 환경"에 있다.

   ```bash
   cloudflared tunnel --url http://localhost:8080
   ```

6. (후원을 해 볼 때) 토스페이먼츠 테스트 키를 받아 `.env`에 넣고 4번의 `dx serve`를 다시 켠다. 받는 법은 아래 "토스페이먼츠 테스트 키 받기"에 있다. 키가 없어도 서버는 켜지고, 후원 칸에 "후원 기능을 쓰려면 토스 테스트 키가 필요해요"만 보인다.

### 환경 변수

| 이름 | 필수 | 예시 / 기본값 | 뜻 |
|---|---|---|---|
| `DATABASE_URL` | 예 | `postgres://chzzk:chzzk@localhost:5433/chzzk` | PostgreSQL 접속 주소 |
| `DATA_DIR` | 아니요 | 기본 `./data` | 영상 보관 폴더. 안에 `videos/`와 업로드 중 임시 파일 `tmp/`가 생긴다. |
| `MAX_UPLOAD_BYTES` | 아니요 | 기본 `2147483648` (2 GiB) | 업로드 최대 크기(바이트) |
| `MEDIAMTX_WEBRTC_URL` | 아니요 | 기본 `http://localhost:8889` | 우리 서버가 송출·시청 연결 요청(WHIP/WHEP)을 넘길 MediaMTX 주소 |
| `MEDIAMTX_API_URL` | 아니요 | 기본 `http://localhost:9997` | 상태 감시기가 "지금 영상이 들어오는 경로" 목록을 읽을 MediaMTX 관리 API 주소 |
| `LIVE_PATH_PREFIX` | 아니요 | 기본 `live` | MediaMTX 경로 앞부분(방송 3번 → `live/3`). 개발할 때 여러 작업 폴더가 MediaMTX 하나를 함께 쓸 때만 바꾼다. |
| `LAN_IP` | 예 (`docker compose`) | `192.168.0.10` | 이 컴퓨터의 와이파이 IP. 앱이 아니라 `docker compose`가 읽어 MediaMTX에 넘긴다(`MTX_WEBRTCADDITIONALHOSTS`). Docker 컨테이너 안에서는 컴퓨터의 와이파이 IP가 보이지 않기 때문이다. |
| `IP`, `PORT` | 아니요 | Dioxus 기본값 | 서버가 받을 주소와 포트 |
| `TOSS_CLIENT_KEY` | 아니요 (후원에 필요) | `test_ck_여기에_내_테스트_클라이언트_키` | 토스페이먼츠 API 개별 연동 **테스트** 클라이언트 키. 브라우저가 결제창을 열 때 쓴다(원래 공개해도 되는 키). |
| `TOSS_SECRET_KEY` | 아니요 (후원에 필요) | `test_sk_여기에_내_테스트_시크릿_키` | 같은 상점의 **테스트** 시크릿 키. 서버가 승인·조회 API를 부를 때만 쓰고 브라우저로는 보내지 않는다. |
| `TOSS_API_URL` | 아니요 | 기본 `https://api.tosspayments.com` | 토스 API 주소. 자동 테스트와 로컬 확인에서 가짜 토스 서버로 바꿀 때만 쓴다. |
| `TOSS_TEST_FAIL_CODE` | 아니요 | 비어 있음(끔). 예: `REJECT_CARD_PAYMENT` | 넣으면 승인 요청에 토스 테스트 헤더 `TossPayments-Test-Code`를 붙여 일부러 실패시킨다. 실패 화면을 확인할 때만 쓴다. 토스는 테스트 키일 때만 이 헤더를 따른다. |

토스 키는 **둘 다 넣거나 둘 다 비운다.** 둘 다 비우면 후원 기능만 꺼진 채로 켜진다. 하나만 넣거나 `test_`로 시작하지 않는 키(라이브 키 등)를 넣으면 서버가 켜지지 않고 이유를 알려 준다(오류 문구에 키 값은 넣지 않는다). 예를 들면 `TOSS_SECRET_KEY는 토스 테스트 키(test_로 시작)여야 합니다. 이 서버는 실제 결제를 하지 않습니다`다.

`.env` 예시(토스 키 두 줄은 자리표시자다. 아래 "토스페이먼츠 테스트 키 받기"에서 받은 내 키로 바꾼다):

```bash
DATABASE_URL=postgres://chzzk:chzzk@localhost:5433/chzzk
DATA_DIR=./data
MAX_UPLOAD_BYTES=2147483648
MEDIAMTX_WEBRTC_URL=http://localhost:8889
MEDIAMTX_API_URL=http://localhost:9997
LAN_IP=192.168.0.10
TOSS_CLIENT_KEY=test_ck_여기에_내_테스트_클라이언트_키
TOSS_SECRET_KEY=test_sk_여기에_내_테스트_시크릿_키
# 실패 화면을 볼 때만 앞의 #을 지운다
# TOSS_TEST_FAIL_CODE=REJECT_CARD_PAYMENT
```

`.env.example`, `docker-compose.yml`의 값은 모두 내 컴퓨터에서만 쓰는 개발용 값이다. 실제 비밀 값은 저장소에 없고, `.env`와 보관 폴더(`/data`)는 git에서 제외한다. **토스 키는 `.env`에만 두고 저장소에 올리지 않는다.** `.env.example`의 토스 키 줄은 주석 처리된 자리표시자다. 3단계에서 새로 생긴 환경 변수는 없었고, 4단계에서 위 `TOSS_` 네 개가 생겼다. 로그인 유지 기간(7일), 아이디·비밀번호·댓글 규칙, 후원 금액·메시지 규칙, 주문서 만료 시간(30분)은 코드에 상수로 있다. 세션 값은 로그인할 때마다 서버가 새로 만들며 저장소나 설정 파일에 들어가지 않는다.

## 토스페이먼츠 테스트 키 받기

후원 결제에는 토스페이먼츠의 **API 개별 연동 테스트 키** 한 쌍이 필요하다. 사업자 등록이나 계약 없이 이메일 가입만으로 받을 수 있고, 테스트 키로 한 결제는 실제로 돈이 나가지 않는다.

1. https://app.tosspayments.com/signup 에서 가입한다. 가입하면 "개발 연동 체험 상점"이 생긴다.
2. 개발자센터의 API 키 화면 https://developers.tosspayments.com/my/api-keys 를 연다.
3. **"API 개별 연동 키"** 칸의 테스트 키 두 개를 복사한다.
   - 클라이언트 키: `test_ck_`로 시작한다 → `.env`의 `TOSS_CLIENT_KEY`
   - 시크릿 키: `test_sk_`로 시작한다 → `.env`의 `TOSS_SECRET_KEY`
   - 같은 화면의 **결제위젯 연동 키**(`test_gck_`, `test_gsk_`)는 쓰지 않는다. 위젯 키는 결제위젯이라는 다른 연동 방식의 키라서, 결제창(API 개별 연동)으로 결제하는 이 서비스와 짝이 맞지 않는다([ADR 0007](docs/adr/0007-donations-via-toss-test-mode.md)).
   - `live_`로 시작하는 라이브 키는 넣지 않는다. 넣으면 서버가 켜지지 않는다.
4. `.env`에 두 줄을 넣고 `dx serve`를 다시 켠다. 서버 로그에 "TOSS_CLIENT_KEY·TOSS_SECRET_KEY가 없어 후원 기능을 끈 채로 켭니다."가 **나오지 않으면** 후원 기능이 켜진 것이다. 상세 화면의 후원 칸에 금액 버튼과 "후원하기"가 보인다.

토스 문서에 예전에 실려 있던 공용 테스트 키는 2026년 11월부터 쓸 수 없다. 내 계정에서 받은 키를 쓴다. 개발자센터에서는 내가 한 테스트 결제를 "테스트 결제내역"(https://developers.tosspayments.com/my/payment-logs)에서 볼 수 있다. 시크릿 키가 밖에 알려졌으면 같은 화면에서 다시 발급받는다.

## 휴대폰 접속 환경 (라이브 송출)

휴대폰으로 송출하려면 두 가지가 필요하다.

1. **HTTPS 주소**: 휴대폰 브라우저는 `https://` 주소(또는 `localhost`)에서만 카메라를 쓰게 해 준다. `http://192.168.x.x:8080`으로 들어오면 송출 화면에 "HTTPS 주소로 접속해야 해요" 안내가 나온다. 그래서 Cloudflare 무료 터널로 HTTPS 주소를 만든다. Cloudflare 계정은 필요 없다.
2. **같은 와이파이**: 휴대폰과 컴퓨터를 같은 와이파이에 연결한다. 내 컴퓨터에서 실행할 때는 휴대폰의 모바일 데이터(LTE·5G)로 송출되지 않는다.

배포 서버(https://chzzk.haroobuzii.com)에서는 둘 다 필요 없다. 이미 HTTPS이고 서버에 공인 IP가 있어, 터널 없이 휴대폰이 LTE·5G나 아무 와이파이에서 송출할 수 있다.

### cloudflared 설치

```bash
# macOS
brew install cloudflared
cloudflared --version
```

다른 운영체제는 [Cloudflare 문서](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/)에서 설치 파일을 받는다.

### 터널 실행

앱(`dx serve`)을 켜 둔 채 다른 터미널에서 실행한다.

```bash
cloudflared tunnel --url http://localhost:8080
```

몇 초 뒤 출력 중간에 아래처럼 생긴 주소가 나온다. 이 주소를 휴대폰 브라우저에서 연다.

```
Your quick Tunnel has been created! Visit it at (it may take some time to be reachable):
https://<무작위 단어들>.trycloudflare.com
```

- 주소는 터널을 실행할 때마다 바뀐다. 주소가 바뀌어도 앱이나 `.env`는 고칠 필요가 없다.
- 터널을 끄려면 그 터미널에서 Ctrl+C를 누른다.
- 처음 몇 초는 주소가 열리지 않을 수 있다. 잠시 뒤 새로고침한다.
- 컴퓨터에서 시청할 때는 터널 없이 http://localhost:8080 을 써도 된다. 터널 주소로 시청해도 된다.
- **로그인은 주소마다 따로다.** 브라우저는 주소(터널 주소, `localhost`)마다 쿠키를 따로 둔다. 컴퓨터의 `localhost`에서 로그인했어도 휴대폰의 터널 주소에서는 다시 로그인해야 한다. 터널 주소가 바뀌어도(터널을 다시 실행하면) 다시 로그인한다. 아이디와 비밀번호는 같으니 새로 가입할 필요는 없다.

## 카메라·마이크 권한

송출 화면(`/live/new`)에 들어가면 브라우저가 카메라와 마이크 사용을 묻는다. 둘 다 허용해야 방송을 시작할 수 있다.

### iOS Safari

- **처음 허용**: 터널 주소로 송출 화면을 열면 "카메라 및 마이크에 접근하려고 합니다" 창이 뜬다. "허용"을 누른다.
- **거절했을 때 다시 허용**
  1. 주소창 왼쪽의 "가가"(또는 페이지 설정) 아이콘을 누른다.
  2. "웹 사이트 설정"에서 카메라와 마이크를 "허용"(또는 "묻기")으로 바꾼다.
  3. 페이지를 새로고침한다.
- 위 메뉴에서 바꿀 수 없으면 설정 앱 → 앱 → Safari → (웹 사이트 설정의) 카메라, 마이크를 "묻기"나 "허용"으로 바꾼다. iOS 버전에 따라 설정 → Safari 아래에 있다.
- Safari는 "묻기"일 때 같은 주소에서도 다시 물을 수 있다. 터널 주소가 바뀌면 다른 사이트로 보고 처음부터 다시 묻는다.

### Android Chrome

- **처음 허용**: 송출 화면을 열면 "카메라 및 마이크를 사용하려고 합니다" 창이 뜬다. "이번 방문 동안 허용" 또는 "앱 사용 중에만 허용"을 누른다.
- **거절했을 때 다시 허용**
  1. 주소창 왼쪽의 사이트 정보 아이콘(자물쇠 또는 조절 아이콘)을 누른다.
  2. "권한"(또는 "사이트 설정")에서 카메라와 마이크를 "허용"으로 바꾼다.
  3. 페이지를 새로고침한다.
- 그래도 안 되면 휴대폰의 설정 → 애플리케이션 → Chrome → 권한에서 카메라와 마이크가 허용되어 있는지 확인한다. 휴대폰 자체가 Chrome의 카메라 사용을 막고 있으면 사이트 권한만으로는 쓸 수 없다.

권한이 없으면 송출 화면에 "카메라·마이크 권한이 없어 방송을 시작할 수 없어요…" 안내가 나오고 방송은 시작되지 않는다. 다른 앱(카메라, 영상 통화 등)이 카메라를 쓰고 있으면 "카메라를 다른 앱이 쓰고 있어요" 안내가 나온다. 그 앱을 닫고 다시 시도한다.

## 직접 확인 절차

### 1단계: 녹화 방송

준비: 재생해 볼 MP4 파일 하나. 휴대폰으로 찍은 영상이나 가지고 있는 MP4를 쓰면 된다. 없으면 ffmpeg로 10초짜리 시험 영상을 만들 수 있다.

```bash
ffmpeg -f lavfi -i testsrc=duration=10:size=640x360:rate=24 -f lavfi -i sine=frequency=440:duration=10 -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart -shortest sample.mp4
```

3단계부터 등록에는 로그인이 필요하다. 아래 2번에서 "녹화 올리기"를 누르면 로그인 화면이 먼저 나오니, "회원가입"으로 아이디를 하나 만들면(가입하면 바로 로그인된다) 등록 화면으로 돌아온다.

1. **빈 목록**: http://localhost:8080 을 열면 "아직 방송이 없습니다"와 등록 버튼이 보인다.
2. **등록**: 머리글의 "녹화 올리기"를 누르고(로그인하지 않았으면 로그인·가입 뒤 돌아온다) 제목과 MP4 파일을 골라 "등록"을 누른다. 진행률이 100%까지 오른 뒤 새 방송의 상세 화면으로 이동한다.
3. **거절**: 등록 화면에서 제목을 비우거나, MP4가 아닌 파일을 골라 등록하면 화면에 이유가 나오고 방송이 생기지 않는다.
4. **목록**: 첫 화면에 방금 등록한 방송이 카드로 맨 앞에 보인다. 하나 더 등록하면 새 방송이 맨 앞에 온다.
5. **상세**: 카드를 누르면 `/broadcasts/번호` 상세 화면이 나오고 제목과 등록 시각이 보인다. 이 주소를 새 창에 붙여 넣어도 같은 방송이 나온다.
6. **재생과 건너뛰기**: 재생 버튼을 누르면 영상이 재생된다. 재생 막대의 중간을 누르면 그 지점으로 바로 이동한다.
7. **없는 방송**: http://localhost:8080/broadcasts/999999 를 열면 "방송을 찾을 수 없습니다"가 보인다.
8. **재시작 뒤 유지**: `dx serve`를 멈췄다가(Ctrl+C) 다시 실행한다. DB도 다시 띄워 보려면 `docker compose down` 뒤 `docker compose up -d`를 한다(`-v`를 붙이면 데이터가 지워지므로 붙이지 않는다). 목록과 상세 화면에 방송이 그대로 있고 영상도 재생된다.

#### 선택 확인: 휴대폰에서 등록과 재생

컴퓨터와 휴대폰이 같은 와이파이에 있을 때, 다른 기기에서도 들어올 수 있게 서버를 띄운다.

```bash
dx serve --platform web --addr 0.0.0.0
```

컴퓨터의 내부 IP(맥: 시스템 설정 → Wi-Fi → 세부사항)를 확인하고, 휴대폰 브라우저에서 `http://<컴퓨터 IP>:8080`을 연다. 등록 화면에서 갤러리의 MP4 영상을 골라 등록하고, 상세 화면에서 재생해 본다. 영상 재생기에는 `playsinline`을 넣어 iOS Safari에서도 화면 안에서 재생된다. 아래 라이브 송출과 달리 녹화 방송 등록에는 HTTPS가 필요 없지만, 터널 주소로 들어와도 똑같이 된다.

### 2단계: 라이브 방송

준비

- 위 "실행 방법" 1~5단계: `.env`의 `LAN_IP`, `docker compose up -d`, `dx serve --platform web`, `cloudflared tunnel --url http://localhost:8080`
- 휴대폰과 컴퓨터를 같은 와이파이에 연결한다. (배포 서버 https://chzzk.haroobuzii.com 에서 해 볼 때는 터널도 같은 와이파이도 필요 없다. 아래 절차의 터널 주소와 `localhost`를 배포 서버 주소로 바꿔 읽는다.)
- 휴대폰 브라우저(iOS Safari 또는 Android Chrome)에서 터널의 `https://…trycloudflare.com` 주소를 연다.
- 3단계부터 라이브 시작에는 로그인이 필요하다. 휴대폰의 터널 주소에서 로그인한다(컴퓨터의 `localhost`에서 한 로그인과는 따로다). 아직 가입하지 않았으면 "회원가입"으로 아이디를 만든다.

1. **휴대폰에서 송출 시작**
   1. 휴대폰에서 머리글의 "라이브 시작"을 누른다. 로그인하지 않았으면 로그인 화면이 나오고, 로그인하면 송출 화면으로 돌아온다.
   2. 카메라·마이크 권한을 묻는 창에서 허용한다. 후면 카메라 미리보기가 나온다. 미리보기에서는 내 목소리가 다시 나오지 않는다.
   3. 제목을 넣고 "방송 시작"을 누른다. 잠깐 "연결하는 중…"이 보인 뒤 빨간 LIVE 표시, "방송 중입니다", 시청 주소가 나온다.
   4. 제목을 비우고 시작하면 이유가 나오고 시작되지 않는다.
2. **컴퓨터의 "지금 라이브"에서 시청**
   1. 컴퓨터에서 http://localhost:8080 을 연다(이미 열려 있으면 5초 안에 저절로 갱신된다).
   2. 맨 위 "지금 라이브" 칸과 전체 목록에 방금 시작한 방송이 빨간 LIVE 표시, 시작 시각과 함께 보인다.
   3. 카드를 누르면 휴대폰 카메라 영상이 1초 안팎의 지연으로 나온다. 처음에는 소리가 꺼져 있으니 "소리 켜기"를 누른다.
   4. 휴대폰 송출 화면의 "복사"로 복사한 시청 주소를 다른 기기에서 열어도 같은 방송이 나온다.
3. **카메라 전환**: 휴대폰에서 "카메라 전환"을 누른다. 컴퓨터의 시청 화면이 끊기지 않고 전면 카메라 영상으로 바뀐다. 다시 누르면 후면으로 돌아간다.
4. **송출 종료**
   1. 휴대폰에서 "방송 종료"를 누른다. "방송을 종료했습니다"가 나오고 카메라가 꺼진다.
   2. 컴퓨터의 시청 화면에 몇 초(최대 5초 남짓) 안에 "방송이 종료되었습니다"가 나온다.
   3. 목록에서는 "지금 라이브" 칸이 사라지고(다른 방송 중인 방송이 없을 때), 전체 목록의 카드 표시가 "종료"로 바뀐다.
   4. 종료된 방송의 상세 화면에는 시작 시각과 방송한 시간이 나온다.
5. **송출 화면을 닫아 자동 종료**
   1. 1번처럼 새 방송을 시작하고, 컴퓨터에서 시청 화면을 띄워 둔다.
   2. 휴대폰에서 송출 중인 브라우저 탭을 닫는다.
   3. 몇 초 안에 컴퓨터의 시청 화면에 "방송이 종료되었습니다"가 나오고, 목록의 표시가 "종료"로 바뀐다.

### 3단계: 로그인·권한과 댓글

창 세 개로 세 사람을 흉내 낸다. 시크릿 창끼리는 쿠키를 함께 쓰는 브라우저가 있으니, 시크릿 창 두 개가 필요할 때는 서로 다른 브라우저(예: Chrome 시크릿 창과 Safari 개인 정보 보호 창)를 쓴다.

| 창 | 사람 | 준비 |
|---|---|---|
| 일반 창 | 사용자 A (소유자) | http://localhost:8080 에서 "로그인" → "회원가입"으로 `usera`를 만든다. |
| 시크릿 창 | 사용자 B (다른 사용자) | 같은 주소에서 `userb`를 만든다. |
| 또 다른 시크릿 창 | 비로그인 | 같은 주소를 열기만 한다. |

> 한 브라우저 안에서 일반 창 두 개를 쓰면 쿠키를 함께 써서 같은 사람이 된다. 브라우저 쿠키는 포트를 가리지 않으므로 `localhost:8080`과 `localhost:8090`도 같은 쿠키를 쓴다. 대신 `http://localhost:8080`과 `http://127.0.0.1:8080`은 다른 주소로 보므로 두 사용자로 나눠 쓸 수 있다.

1. **회원가입·로그인·로그아웃** (사용자 A 창)
   1. 가입 화면에서 아이디 `a`(1자)나 비밀번호 `short`(5자)로 가입하면 이유가 나오고 가입되지 않는다. B 창에서 `UserA`(대소문자만 다름)로 가입하면 "이미 쓰는 아이디예요"가 나온다.
   2. 제대로 가입하면 바로 로그인되고, 머리글에 "usera님"과 "로그아웃"이 보인다.
   3. "로그아웃"을 누르면 머리글이 "로그인"으로 바뀐다. 틀린 비밀번호로 로그인하면 "아이디 또는 비밀번호가 맞지 않아요"가 나온다. 맞는 비밀번호로 다시 로그인한다.
2. **로그인이 필요한 화면** (비로그인 창)
   1. "녹화 올리기"나 "라이브 시작"을 누르면 로그인 화면(`/login?next=…`)으로 간다. 여기서 로그인하면 누르려던 화면으로 돌아온다(확인 뒤 다시 로그아웃해 비로그인으로 돌려 둔다).
   2. 주소창에 `http://localhost:8080/login?next=https://example.com` 을 넣고 로그인하면 바깥 사이트가 아니라 첫 화면으로 간다.
3. **등록과 소유자** (사용자 A 창): 녹화 방송 하나를 등록한다. 목록 카드와 상세 화면에 `usera`가 보인다. 1·2단계에서 만든 방송이 있으면 "익명"으로 보인다.
4. **제목 수정·삭제 버튼**
   1. A 창의 그 방송 상세 화면에는 "제목 수정"과 "삭제"가 보인다. B 창과 비로그인 창에서 같은 주소를 열면 두 버튼이 없다.
   2. A 창에서 "제목 수정"을 누르고 제목을 바꿔 "저장"한다. 제목을 비우고 저장하면 이유가 나온다. B 창을 새로고침하면 새 제목이 보인다.
   3. "익명" 방송의 상세 화면에는 A 창에서도 버튼이 없다.
5. **댓글**
   1. 비로그인 창의 상세 화면 아래에는 댓글 입력 칸 대신 "로그인하고 댓글을 남겨 보세요"와 로그인 링크가 보인다. 댓글 목록은 보인다.
   2. A 창에서 댓글을 쓴다. 목록 끝에 `usera`, 쓴 시각과 함께 바로 나온다. 빈 칸(공백뿐인 글 포함)으로 등록하면 "댓글을 입력해 주세요"가 나오고 등록되지 않는다. 입력 칸은 300자까지만 받고, 화면을 거치지 않고 더 긴 글을 보내면 서버가 400으로 거절한다.
   3. B 창에서 댓글을 쓴다. A 창에는 A의 댓글에만, B 창에는 B의 댓글에만 "삭제"가 보인다. B 창에서 자기 댓글을 지우면 사라진다.
6. **라이브 시작·송출·종료** (컴퓨터만으로도 된다. 카메라가 있는 노트북이면 `localhost`에서 HTTPS 없이 카메라를 쓸 수 있다. 휴대폰으로 하려면 위 "2단계: 라이브 방송"처럼 터널 주소에서 A로 로그인한다)
   1. A 창에서 "라이브 시작"으로 방송을 시작한다. B 창과 비로그인 창의 "지금 라이브"에 `usera`의 방송이 보이고 시청된다.
   2. 시청 중인 B 창과 비로그인 창의 댓글이 3초 안에 새 댓글을 따라온다(A 창에서 댓글을 써 본다).
   3. A 창에서 방송 중에 "제목 수정"으로 제목을 바꾸면 B 창의 시청 화면에 5초 안에 반영된다.
   4. A가 송출 화면 탭은 그대로 두고 다른 탭에서 그 방송의 상세 화면을 열면 "방송 종료"가 보인다. B 창과 비로그인 창에는 없다. A의 "방송 종료"를 누르면 모든 창에 몇 초 안에 "방송이 종료되었습니다"가 나온다.
   5. 종료된 라이브 방송에도 댓글을 쓸 수 있다.
7. **삭제**
   1. A 창에서 "삭제"를 누르면 "정말 삭제할까요?"가 뜬다. "취소"하면 그대로다.
   2. 확인하면 목록으로 가고 방송이 사라진다. B 창에서 그 주소를 새로고침하면 "방송을 찾을 수 없습니다"(404)가 나온다. 녹화 방송 상세 화면은 저절로 다시 묻지 않으므로 새로고침해야 바뀐다.
   3. 방송 중인 라이브 방송을 지우면 송출이 끊긴 뒤 사라진다. 그 방송을 시청 중이던 B 창에는 새로고침하지 않아도 몇 초 안에 "방송을 찾을 수 없습니다"가 나온다.

### 화면을 거치지 않는 요청으로 확인 (`curl`)

화면에서 버튼을 숨기는 것만으로는 막을 수 없다. 아래처럼 요청을 직접 보내도 서버가 거절하는지 본다. `-c 파일`은 받은 쿠키를 그 파일에 저장하고, `-b 파일`은 그 쿠키를 붙여 보낸다. 파일 하나가 브라우저 한 개(사용자 한 명)인 셈이다. `-w '%{http_code}'`는 상태 코드를 마지막에 찍는다.

`curl`은 `Origin`이나 `Sec-Fetch-Site` 헤더를 붙이지 않으므로 다른 사이트 요청 막기(CSRF)에 걸리지 않고 쿠키 규칙만 따른다([ADR 0006](docs/adr/0006-server-sessions-in-cookies.md)). 앱을 8080이 아닌 포트로 띄웠으면 `B`를 바꾼다. 아래 방송 번호(`1`, `2`)와 댓글 번호(`1`)는 빈 DB에서 시작했을 때의 값이니, 이미 방송이 있으면 응답의 `id`로 바꿔 넣는다.

```bash
B=http://localhost:8080
J='Content-Type: application/json'

# 사용자 A, B 가입(이미 있으면 /api/auth/login 으로 같은 내용을 보내 쿠키를 받는다)
curl -s -w ' %{http_code}\n' -c a.txt -H "$J" -d '{"username":"usera","password":"password-a1"}' $B/api/auth/signup
# {"username":"usera"} 201
curl -s -w ' %{http_code}\n' -c b.txt -H "$J" -d '{"username":"userb","password":"password-b1"}' $B/api/auth/signup
# {"username":"userb"} 201
curl -s -w ' %{http_code}\n' -b a.txt $B/api/auth/me
# {"username":"usera"} 200

# 로그인 없이 등록·라이브 시작 → 401
curl -s -w ' %{http_code}\n' -F title=몰래 -F video=@sample.mp4 $B/api/broadcasts
# {"code":"login_required","message":"로그인이 필요해요."} 401
curl -s -w ' %{http_code}\n' -H "$J" -d '{"title":"몰래"}' $B/api/live
# {"code":"login_required",...} 401

# A가 녹화 방송(1번)과 라이브 방송(2번)을 만든다
curl -s -w ' %{http_code}\n' -b a.txt -F title=A의방송 -F video=@sample.mp4 $B/api/broadcasts
# {"id":1} 201
curl -s -w ' %{http_code}\n' -b a.txt -H "$J" -d '{"title":"A 라이브"}' $B/api/live
# {"id":2} 201

# B가 A의 방송을 고치거나 지우거나 끄려 한다 → 403
curl -s -w ' %{http_code}\n' -b b.txt -X PATCH -H "$J" -d '{"title":"B가 바꿈"}' $B/api/broadcasts/1
# {"code":"forbidden","message":"권한이 없어요."} 403
curl -s -w ' %{http_code}\n' -b b.txt -X DELETE $B/api/broadcasts/1
# {"code":"forbidden",...} 403
curl -s -w ' %{http_code}\n' -b b.txt -X POST $B/api/live/2/end
# {"code":"forbidden",...} 403
curl -s -w ' %{http_code}\n' -b b.txt -H 'Content-Type: application/sdp' --data-binary 'v=0' $B/api/live/2/whip
# {"code":"forbidden",...} 403

# 쿠키 없이 같은 요청 → 401
curl -s -w ' %{http_code}\n' -X DELETE $B/api/broadcasts/1
# {"code":"login_required",...} 401
curl -s -w ' %{http_code}\n' -X POST $B/api/live/2/end
# {"code":"login_required",...} 401

# A의 쿠키라도 다른 사이트에서 온 요청이면 → 403 (CSRF 막기)
curl -s -w ' %{http_code}\n' -b a.txt -H 'Origin: https://evil.example' -X DELETE $B/api/broadcasts/1
# {"code":"forbidden",...} 403

# 댓글: 쿠키 없이 쓰기 → 401, A가 쓰기 → 201, B가 A의 댓글 지우기 → 403
curl -s -w ' %{http_code}\n' -H "$J" -d '{"body":"안녕"}' $B/api/broadcasts/1/comments
# {"code":"login_required",...} 401
curl -s -w ' %{http_code}\n' -b a.txt -H "$J" -d '{"body":"A의 댓글"}' $B/api/broadcasts/1/comments
# {"id":1,"author":"usera","body":"A의 댓글",...,"mine":true} 201
curl -s -w ' %{http_code}\n' -b b.txt -X DELETE $B/api/comments/1
# {"code":"forbidden",...} 403
curl -s -w ' %{http_code}\n' -X DELETE $B/api/comments/1
# {"code":"login_required",...} 401
curl -s -w ' %{http_code}\n' $B/api/broadcasts/1/comments
# [{"id":1,"author":"usera",...,"mine":false}] 200   (누구나 읽는다. 쿠키가 없으니 mine은 false)

# 소유자 A는 된다
curl -s -w ' %{http_code}\n' -b a.txt -X PATCH -H "$J" -d '{"title":"고친 제목"}' $B/api/broadcasts/1
# {"id":1,"title":"고친 제목"} 200
curl -s -w ' %{http_code}\n' -b a.txt -X DELETE $B/api/comments/1
#  204
curl -s -w ' %{http_code}\n' -b a.txt -X DELETE $B/api/broadcasts/1
#  204
curl -s -o /dev/null -w '%{http_code}\n' $B/api/broadcasts/1/video
# 404   (영상도 지워졌다)
curl -s -w ' %{http_code}\n' -b a.txt -X POST $B/api/live/2/end
#  204

# 로그아웃하면 그 쿠키는 바로 무효
curl -s -w ' %{http_code}\n' -b a.txt -X POST $B/api/auth/logout
#  204
curl -s -w ' %{http_code}\n' -b a.txt $B/api/auth/me
# {"username":null} 200
curl -s -w ' %{http_code}\n' -b a.txt -H "$J" -d '{"body":"x"}' $B/api/broadcasts/2/comments
# {"code":"login_required",...} 401
```

`sample.mp4`는 위 "1단계: 녹화 방송"의 ffmpeg 명령으로 만든 파일이다. 확인이 끝나면 `rm a.txt b.txt`로 쿠키 파일을 지운다. 응답의 `created_at` 같은 시각 값은 실행할 때마다 다르다.

### 4단계: 후원

준비

- 위 "실행 방법" 1~4단계와 6단계: `.env`에 내 토스 **테스트** 키 두 개를 넣고 `dx serve --platform web`을 켠다. 컴퓨터 브라우저만으로 된다(휴대폰은 필요 없다).
- 3단계처럼 창 두 개로 두 사람을 흉내 낸다. 일반 창은 방송 소유자 A(`usera`), 다른 브라우저의 시크릿 창은 후원자 B(`userb`)다. 위 `curl` 절에서 만든 아이디라면 비밀번호는 `password-a1`, `password-b1`이다.
- A 창에서 녹화 방송을 하나 등록한다. 그 방송 상세 화면 주소(`/broadcasts/번호`)의 번호를 아래에서 "방송 번호"로 쓴다.

**결제창에 무엇을 넣나**: 토스 테스트 모드에는 따로 정해진 테스트 카드 번호가 없다. 결제창에서 카드사를 고르고 가지고 있는 카드 정보를 넣으면 된다. 테스트 키로 한 결제는 승인되어도 **카드에서 돈이 빠져나가지 않는다**(청구되지 않는다). 후원 칸과 결과 화면 위쪽의 "테스트 결제 · 실제로 돈이 나가지 않아요"를 확인한다. 카드 대신 결제창 안의 간편결제를 골라도 된다.

1. **화면 확인** (두 창)
   1. 비로그인 상태로 상세 화면을 열면 후원 칸에 "아직 후원이 없습니다"와 "로그인하고 후원하기"가 보인다. 누르면 로그인 화면으로 갔다가 로그인 뒤 이 방송으로 돌아온다.
   2. A 창(내 방송)에는 합계와 내역만 있고 금액 버튼과 "후원하기"가 없다. 1·2단계에서 만든 "익명" 방송에도 없다.
   3. B 창에는 1,000원·5,000원·10,000원·50,000원 버튼, "직접 입력", 메시지 칸, "후원하기"가 보인다. 직접 입력에 `999`나 `1050`을 넣고 "후원하기"를 누르면 결제창이 열리지 않고 이유가 나온다.
2. **성공** (B 창)
   1. 5,000원을 고르고 메시지 "응원해요"를 적어 "후원하기"를 누른다. 토스 결제창이 열리고 "usera님에게 후원 5,000원"이 보인다.
   2. 카드 정보를 넣고 결제를 마친다. `/donations/success?paymentKey=…&orderId=…&amount=5000` 주소로 돌아와 잠깐 "결제를 확인하는 중…" 뒤 "후원이 완료되었습니다", "5,000원", "N번 방송에 후원했어요."가 나온다.
   3. "방송으로 돌아가기"를 누르면 후원 칸에 "총 5,000원 · 1건"과 `userb`, 5,000원, "응원해요", 시각이 보인다. A 창과 비로그인 창에서도 같다.
   4. 결과 화면에서 새로고침하거나 뒤로 갔다가 다시 와도 "후원이 완료되었습니다"가 그대로이고 합계는 1건 그대로다.
   5. 다음 확인을 위해 결과 화면의 주소를 복사해 둔다.
3. **실패** (B 창)
   1. `dx serve`를 멈추고(Ctrl+C) `.env`에 `TOSS_TEST_FAIL_CODE=REJECT_CARD_PAYMENT` 한 줄을 넣은 뒤 다시 켠다.
   2. 2번처럼 후원하고 결제창에서 결제를 마친다. 결과 화면에 "후원이 완료되지 않았어요"와 토스가 알려 준 거절 이유가 나온다. 서버가 승인 요청에 테스트 헤더를 붙여 토스가 카드 거절로 답했기 때문이다.
   3. "방송으로 돌아가기"를 누르면 합계와 내역이 그대로다(늘지 않는다).
   4. 끝나면 그 줄을 지우고 `dx serve`를 다시 켠다.
4. **취소** (B 창): 후원하기를 눌러 결제창을 연 뒤 결제하지 않고 결제창을 닫는다(오른쪽 위 X, 또는 결제창의 취소). 컴퓨터에서는 후원 칸 아래에 "결제를 취소했습니다."가 나오고, 휴대폰에서는 `/donations/fail` 화면에 "결제를 취소했습니다"가 나온다. 합계와 내역은 그대로다.
5. **금액 조작 거절**
   1. 2-5에서 복사한 결과 화면 주소의 `amount=5000`을 `amount=100`으로 바꿔 연다. 결과 화면은 주소의 값이 아니라 서버의 주문서 금액(5,000원)을 보여 주고, 이미 확정된 주문서라 합계는 1건 그대로다. 주소를 바꿔도 금액이 바뀌거나 후원이 하나 더 생기지 않는다.
   2. 결제하기 전의 주문서로도 해 본다. 아래 `curl` 블록의 "금액 조작" 부분처럼 B로 10,000원 주문서를 만들고, 그 응답의 `order_id`를 넣어 B 창에서 `http://localhost:8080/donations/success?paymentKey=tgen_tampered&orderId=<order_id>&amount=1000` 을 연다. "후원이 완료되지 않았어요"와 "결제 금액이 주문서와 달라요."가 나오고 합계는 그대로다. 서버는 금액이 다른 것을 보고 토스에 승인을 요청하지도 않는다.
6. **승인 통지 중복** (`curl`): 2번에서 확정된 결제의 결제 키로 같은 승인 통지를 두 번 보내고, 합계가 늘지 않는 것을 본다. 아래 `curl` 블록의 "승인 통지 중복" 부분이다.
7. (선택) **진짜 승인 통지 받기**: 토스는 웹훅 주소로 `localhost`를 받지 않으므로 공개 주소가 필요하다.
   1. 다른 터미널에서 `cloudflared tunnel --url http://localhost:8080`을 실행해 `https://…trycloudflare.com` 주소를 받는다.
   2. 개발자센터의 웹훅 화면 https://developers.tosspayments.com/my/webhooks 에서 "웹훅 등록하기"를 누르고, URL에 `https://<터널 주소>/api/payments/toss-webhook`, 이벤트에 `PAYMENT_STATUS_CHANGED`를 고른다.
   3. 2번처럼 한 번 더 후원한다. 개발자센터의 웹훅 전송 기록에 이 결제의 통지가 200으로 남고, 합계는 이 후원 한 건만큼만 는다(결과 화면과 통지가 둘 다 와도 한 번).
   4. 전송 기록의 "다시 시도"로 같은 통지를 다시 보내도 합계는 그대로다.
   5. 터널 주소는 실행할 때마다 바뀌므로, 터널을 다시 켜면 웹훅 URL도 다시 등록한다. 터널 주소로 접속한 브라우저에서 후원하면 결과 화면도 터널 주소로 돌아온다(로그인은 주소마다 따로다).

#### 화면을 거치지 않는 후원 요청 (`curl`)

`B`는 앱 주소, `N`은 A의 방송 번호(빈 DB에서 녹화 방송 하나를 등록했으면 `1`)다. 쿠키 파일은 3단계 `curl` 절과 같은 방식이다. 3단계 절을 끝까지 했다면 `a.txt`는 로그아웃됐으니 아래처럼 다시 로그인한다.

```bash
B=http://localhost:8080
J='Content-Type: application/json'
N=1

curl -s -w ' %{http_code}\n' -c a.txt -H "$J" -d '{"username":"usera","password":"password-a1"}' $B/api/auth/login
# {"username":"usera"} 200
curl -s -w ' %{http_code}\n' -c b.txt -H "$J" -d '{"username":"userb","password":"password-b1"}' $B/api/auth/login
# {"username":"userb"} 200

# 후원 거절: 비로그인 401, 내 방송 400, 100원 단위가 아님 400
curl -s -w ' %{http_code}\n' -H "$J" -d '{"amount":5000}' $B/api/broadcasts/$N/donations
# {"code":"login_required","message":"로그인이 필요해요."} 401
curl -s -w ' %{http_code}\n' -b a.txt -H "$J" -d '{"amount":5000}' $B/api/broadcasts/$N/donations
# {"code":"own_broadcast","message":"내 방송에는 후원할 수 없어요."} 400
curl -s -w ' %{http_code}\n' -b b.txt -H "$J" -d '{"amount":1050}' $B/api/broadcasts/$N/donations
# {"code":"amount_not_step","message":"후원 금액은 100원 단위로 정해 주세요."} 400

# 금액 조작: B가 10,000원 주문서를 만들고, 돌아온 금액을 1,000원으로 바꿔 승인 확인을 부른다
curl -s -w ' %{http_code}\n' -b b.txt -H "$J" -d '{"amount":10000}' $B/api/broadcasts/$N/donations
# {"order_id":"don_…","amount":10000,"order_name":"usera님에게 후원 10,000원","client_key":"test_ck_…"} 201
O2=<위 응답의 order_id>
curl -s -w ' %{http_code}\n' -H "$J" -d '{"payment_key":"tgen_tampered","order_id":"'$O2'","amount":1000}' $B/api/donations/confirm
# {"status":"failed","broadcast_id":1,"amount":10000,"code":"amount_mismatch","message":"결제 금액이 주문서와 달라요."} 200
# 이 주문서는 실패로 끝났다. 원래 금액으로 다시 불러도 실패 그대로이고 후원은 생기지 않는다.

# 승인 통지 중복: 2번(성공)에서 확정된 결제의 결제 키(P)와 주문 번호(O)를 넣는다
P=<결제 키>
O=<주문 번호>
curl -s $B/api/broadcasts/$N/donations
# {"total_amount":5000,"count":1,"items":[{"donor":"userb","amount":5000,"message":"응원해요",...}],"enabled":true}
NOTICE='{"eventType":"PAYMENT_STATUS_CHANGED","createdAt":"2026-11-22T10:00:00.000000","data":{"paymentKey":"'$P'","orderId":"'$O'","status":"DONE","totalAmount":5000}}'
curl -s -w ' %{http_code}\n' -H "$J" -d "$NOTICE" $B/api/payments/toss-webhook
#  200
curl -s -w ' %{http_code}\n' -H "$J" -d "$NOTICE" $B/api/payments/toss-webhook
#  200
curl -s $B/api/broadcasts/$N/donations
# {"total_amount":5000,"count":1,...}   (두 번 보내도 1건 그대로)

# 꾸며낸 통지: 없는 결제 키는 200으로 받고 무시한다
curl -s -w ' %{http_code}\n' -H "$J" -d '{"data":{"paymentKey":"tgen_forged_123"}}' $B/api/payments/toss-webhook
#  200
curl -s $B/api/broadcasts/$N/donations
# {"total_amount":5000,"count":1,...}   (그대로)
```

결제 키와 주문 번호는 둘 중 한 곳에서 찾는다.

- **DB**: 가장 최근에 확정된 주문서를 본다.

  ```bash
  docker compose exec db psql -U chzzk -d chzzk -c "SELECT order_id, payment_key, amount, status FROM donation_orders WHERE status = 'confirmed' ORDER BY id DESC LIMIT 1"
  ```

- **개발자센터**: 테스트 결제내역(https://developers.tosspayments.com/my/payment-logs)에서 방금 한 결제를 열면 결제 키(paymentKey)와 주문 번호(orderId, `don_`으로 시작)가 있다.

승인 통지를 받으면 서버는 본문의 금액·상태를 쓰지 않고, 결제 키로 토스에 다시 조회한다. 조회 결과 그 결제의 주문서가 이미 확정이면 아무것도 바꾸지 않는다. 그래서 통지 본문의 `totalAmount`를 부풀려 보내도 후원이 생기거나 금액이 바뀌지 않는다. 통지가 결과 화면보다 먼저 오거나 둘이 동시에 오는 경우는 자동 테스트(아래 "승인 통지" 묶음)에서 확인한다. 확인이 끝나면 `rm a.txt b.txt`로 쿠키 파일을 지운다.

### 화면 잠금·앱 전환 시 자동 종료

- 송출 중에 휴대폰 화면을 잠그거나, 다른 앱으로 가거나, 브라우저를 백그라운드로 보내면 휴대폰 브라우저가 카메라를 멈춘다. 영상이 끊기면 서버가 몇 초 안에 알아채고 방송을 **종료**로 바꾼다. 이것은 고장이 아니라 정해진 동작이다.
- 한 번 종료된 방송은 다시 방송 중으로 돌아가지 않는다. 계속하려면 "라이브 시작"으로 새 방송을 시작한다.
- 송출하는 동안에는 화면이 저절로 꺼지지 않게 막는다. 브라우저가 이 기능을 지원하지 않으면 "송출 중에는 화면을 켜 두세요" 안내가 나오니, 그때는 직접 화면을 켜 둔다. 휴대폰의 저전력 모드에서는 막기가 듣지 않을 수 있다.
- 와이파이가 끊겨도 같은 방식으로 종료된다.

### 잘 안 될 때

| 증상 | 확인할 것 |
|---|---|
| "HTTPS 주소로 접속해야 해요" | 휴대폰에서 `http://…` 주소로 들어왔다. 터널의 `https://…trycloudflare.com` 주소로 연다. |
| "송출 서버와 연결하지 못했어요" | (내 컴퓨터에서 실행할 때) 휴대폰과 컴퓨터가 같은 와이파이인지, `.env`의 `LAN_IP`가 지금 와이파이 IP와 같은지, `LAN_IP`를 바꾼 뒤 `docker compose up -d`를 다시 했는지 확인한다. 손님용 와이파이·회사 와이파이처럼 기기끼리 막힌 망이면 다른 와이파이를 쓴다. 맥의 방화벽이 Docker의 연결을 막고 있지 않은지도 본다. |
| 시청 화면이 검게 나온다 | "소리 켜기"를 누르거나 영상을 한 번 누른다. 그래도 안 나오면 새로고침한다. |
| 터널 주소가 열리지 않는다 | `dx serve`가 켜져 있는지, 터널 명령의 포트가 `dx serve`의 포트와 같은지 확인한다. 막 만든 주소는 몇 초 뒤에 열린다. |
| 서버가 "…는 토스 테스트 키(test_로 시작)여야 합니다"나 "TOSS_SECRET_KEY가 없습니다"로 켜지지 않는다 | `.env`의 토스 키가 API 개별 연동 **테스트** 키(`test_ck_`, `test_sk_`)인지, 두 줄이 다 있는지 본다. 라이브 키는 받지 않는다. 후원을 안 쓸 거면 두 줄을 다 지운다. |
| 후원 칸에 "후원 기능을 쓰려면 토스 테스트 키가 필요해요" | 서버에 토스 키가 없다. `.env`에 두 줄을 넣고 `dx serve`를 다시 켠다. |
| "후원하기"를 눌러도 결제창이 열리지 않는다 | "토스 결제 모듈을 불러오지 못했어요"면 인터넷 연결이나 광고 차단 확장 프로그램이 `js.tosspayments.com`을 막고 있지 않은지 본다. 다른 이유가 나오면 클라이언트 키가 위젯 키(`test_gck_`)가 아닌지 본다. |
| 결과 화면에 "결제 결과를 아직 확인하지 못했어요" | 서버가 토스에 닿지 못했다. 주문서는 결제 대기로 남아 있으니 잠시 뒤 결과 화면을 새로고침한다. |

## 테스트

DB 테스트는 실제 PostgreSQL이 필요하다. `#[sqlx::test]`가 테스트마다 빈 임시 DB를 만들고 끝나면 지우므로, 개발용 데이터에는 영향이 없다. 영상 보관 폴더도 테스트마다 임시 폴더를 쓴다. 라이브 방송 테스트는 진짜 MediaMTX 대신 테스트 안에서 띄우는 **가짜 MediaMTX**(작은 axum 서버)를 쓰므로, MediaMTX 컨테이너나 카메라가 없어도 된다. 후원 테스트도 같은 방식으로 **가짜 토스 서버**(`src/donations/fake_toss.rs`)를 띄워 `TOSS_API_URL` 자리에 끼우므로, 토스 키나 인터넷 연결이 없어도 된다. 가짜 토스는 받은 승인·조회 요청(헤더 포함)을 기록하고, 테스트가 정한 대답(`DONE`, 다른 금액, 카드 거절, 이미 처리됨, 내부 오류 등)을 돌려준다.

```bash
docker compose up -d
set -a; . ./.env; set +a
cargo test --no-default-features --features server
```

경고까지 오류로 다루려면(아래 결과는 이렇게 실행했다) 앞에 `RUSTFLAGS="-D warnings"`를 붙인다.

```bash
RUSTFLAGS="-D warnings" DATABASE_URL=postgres://chzzk:chzzk@localhost:5433/chzzk cargo test --no-default-features --features server
```

테스트는 서버를 띄우지 않고 HTTP 라우터에 요청을 직접 넣어, 응답과 그 뒤의 조회 결과를 본다. 상태 감시기는 "한 번 맞추기" 동작을 테스트가 직접 부르고, 지금 시각을 넘겨 30초 경과를 흉내 낸다.

4단계 테스트는 3단계의 손님(비로그인, 소유자 A, 다른 사용자 B)으로 우리 서버의 HTTP 라우터에 요청을 넣고, 응답과 그 뒤의 후원 합계·내역·주문서 상태, 가짜 토스가 받은 요청으로 판단한다. 만료 정리는 "한 번 정리" 함수를 테스트가 지금 시각을 넘겨 부른다.

| 묶음 (4단계) | 확인하는 것 |
|---|---|
| 주문서 만들기 | 비로그인 401. 소유자 없는 방송·내 방송, 금액 위반(999, 500,100, 1,050), 101자 메시지는 400. 없는 방송 404, 토스 키가 없으면 503(내역은 볼 수 있다). 성공하면 201이고 결제 대기라 합계·내역에 없다. 받는 사람은 방송 소유자, 금액·메시지는 서버가 받은 값이다. |
| 내역 | 누구나 보고, 확정된 후원만 최신순으로 합계와 함께 나온다. 방송을 지워도 주문서는 남고 그 방송의 내역은 404다. |
| 승인 확인 | 토스가 `DONE`과 같은 금액·주문 번호로 답하면 확정되고 합계·내역에 나온다. 돌아온 금액이 다르면 토스를 부르지 않고 실패. 토스 응답의 금액·주문 번호가 다르거나 상태가 `DONE`이 아니면 확정되지 않는다. 거절 오류는 주문 번호로 다시 조회한 뒤 실패, "이미 처리됨" 오류인데 조회 결과가 `DONE`이면 확정. 토스 내부 오류면 결제 대기로 남고 다시 확인할 수 있다. 승인 요청에 Basic 인증과 `Idempotency-Key`가 붙고, `TOSS_TEST_FAIL_CODE`를 정하면 테스트 헤더가 붙는다. 없는 주문서는 404이고 토스를 부르지 않는다. |
| 한 번만 확정 | 같은 확인을 두 번 보내거나 동시에 보내도 한 번만 확정되고 같은 결과다. 같은 DB에 새로 연결해도 확정된 후원이 그대로다. |
| 승인 통지 | 같은 통지를 두 번, 또는 동시에 여러 번 보내도 후원은 하나다. 통지가 먼저 오고 확인이 나중에 와도, 그 반대여도, 둘이 동시에 와도 하나다. 본문의 금액을 부풀려도 조회한 금액으로만 판단하고, 조회한 금액이 주문서와 다르면 확정하지 않는다. 모르는 결제 키, 우리 주문서가 아닌 결제, 형식이 틀린 본문은 200이고 아무것도 생기지 않는다. 조회 결과가 취소·중단·만료면 주문서가 그에 맞게 바뀌고, 아직 끝나지 않은 결제면 결제 대기로 둔다. 토스 키가 없어도 200이고, `Origin` 없는 통지는 CSRF 확인에 막히지 않는다. |
| 실패·취소·만료 | 후원자가 취소 코드(`PAY_PROCESS_CANCELED`, SDK의 `USER_CANCEL`)로 보고하면 취소, 다른 코드면 실패가 되고 이유가 남는다. 다른 사용자가 보고하면 204이고 그대로, 비로그인은 401. 주문 번호가 없거나 없는 주문서면 204. 확정·취소·만료된 주문서는 보고로 바뀌지 않는다. 정리하면 30분이 지난 결제 대기는 만료되고(토스에 묻지 않음), 30분 전 것과 확정·취소된 주문서는 그대로다. 만든 지 29분이면 아직 확정할 수 있고, 만료된 주문서로 확인하면 토스에 승인을 요청하지 않는다. |
| 단위 | 금액·메시지 규칙(경계값, 100원 단위, 공백), 금액 쉼표 표시, 주문 번호(토스 규칙에 맞고 매번 다름), 토스 키 검사(둘 다 없음, 하나만 있음, `test_`가 아닌 키. 오류 문구와 디버그 출력에 키 값이 나오지 않음), 결과 화면(돌아온 주소 읽기, 취소·실패 문구, 주소보다 서버가 알려 준 상태를 믿음) |

3단계 테스트는 손님 세 종류로 요청을 보낸다. 쿠키 없는 비로그인 손님, 진짜 가입 API로 쿠키를 받은 소유자 A, 다른 아이디로 쿠키를 받은 다른 사용자 B다. 1·2단계 테스트는 본문을 바꾸지 않았다. 로그인이 새 전제가 되었으므로 등록 요청과 라이브 시작을 만드는 공용 도우미에서만 A의 쿠키를 붙인다. 송출 키 자체를 확인하던 2단계 테스트(키 해시 저장, 틀린 키 401)는 같은 뜻의 소유자 테스트(비로그인 401, 다른 사용자 403)로 바꿨다.

| 묶음 (3단계) | 확인하는 것 |
|---|---|
| 가입·로그인 | 가입하면 201과 `HttpOnly`·`SameSite=Lax` 쿠키가 오고, 그 쿠키로 `me`가 아이디를 돌려준다. 규칙 위반(128자를 넘는 비밀번호 포함) 400, 대소문자만 다른 같은 아이디 409. 로그인 200, 없는 아이디와 틀린 비밀번호는 둘 다 401에 같은 문구. 로그아웃 뒤 같은 쿠키는 `me`가 null이고 로그인이 필요한 요청은 401. 만료된 세션은 로그인으로 치지 않는다. |
| 방송 권한 | 등록·라이브 시작·제목 수정·삭제·송출 연결(POST·PATCH·DELETE)·종료마다 비로그인 401, 다른 사용자 403, 소유자 성공. 거절된 뒤에는 방송·상태·파일이 그대로이고, 송출 거절이면 가짜 MediaMTX에 요청이 가지 않는다. 로그인해 만든 방송에는 소유자가 기록된다. |
| 소유자 없는 방송 | 1·2단계에서 만든 방송의 수정·삭제는 누구든 403. |
| 삭제 | 녹화 방송을 지우면 영상 파일과 댓글이 사라지고 이후 조회는 404. 방송 중인 라이브 방송을 지우면 가짜 MediaMTX에 송출 끊기 요청이 간다. |
| 제목 수정 | 고치면 목록·상세에 새 제목이 보인다. 위반은 400. |
| 댓글 | 비로그인 쓰기 401, 로그인 쓰기 201(목록 끝에 작성자와 함께), 빈 댓글·301자 댓글 400, 없는 방송 404. 목록은 누구나 오래된 순으로 보고 `mine`은 작성자에게만 참. 남의 댓글 삭제 403, 내 댓글 삭제 204, 없는 댓글 404. |
| CSRF | 다른 출처의 `Origin`이나 `Sec-Fetch-Site: cross-site`를 단 상태 변경 요청은 쿠키가 있어도 403. |
| 재시작 | 같은 DB에 새로 연결해도 쿠키 로그인, 소유자, 댓글이 그대로다. |
| 단위 | 아이디·비밀번호·댓글 본문 규칙(경계값, 한글, 이모지), 로그인 뒤 돌아갈 `next` 주소 검사 |

| 묶음 (1·2단계) | 확인하는 것 |
|---|---|
| 등록 | 제목과 MP4로 등록하면 201과 방송 번호가 오고 목록·조회에 나타난다. 영상이 보관 폴더에 저장되고 DB에는 상대 위치가 남는다. 목록은 최신순이다. 같은 제목도 된다. 앞뒤 공백은 지운다. |
| 거절 | 빈 제목, 공백뿐인 제목, 101자 제목, 아주 긴 제목 칸(메모리에 모으지 않음), 파일 없음, `.mp4`가 아닌 확장자, 확장자만 `.mp4`인 다른 파일, 최대 크기 초과(413), 중간에 끊긴 업로드. 모두 방송도 파일(임시 파일 포함)도 남기지 않는다. 거절된 뒤 다시 등록할 수 있다. |
| 영상 전송 | Range 없는 요청은 200과 전체 파일, Range 요청은 206과 정확한 바이트 범위. 없는 번호와 번호가 아닌 값은 404. |
| 재시작 | 같은 DB에 새로 연결하고 라우터를 다시 만들어도 방송과 영상이 그대로 조회된다. 라이브 방송의 상태와 시각도 그대로다. |
| 라이브 시작 | (로그인한 A로) 201과 방송 번호가 오고, 준비 상태라 목록·조회에는 아직 없다. 제목 규칙 위반은 400. |
| 송출 연결 | 비로그인 401, 다른 사용자 403이고 가짜 MediaMTX에 요청이 가지 않는다(2단계의 "키 없음·틀린 키 401"을 바꿈). 소유자면 answer가 돌아오고 `Location`은 우리 서버 주소다. 준비가 아닌 방송은 409, 없는 번호는 404. 세션의 PATCH·DELETE도 소유자를 확인한다. |
| 상태 감시 | 경로에 영상이 들어오면 방송 중(시작 시각 기록, 목록에 나타남), 경로가 사라지면 종료(종료 시각 기록). 준비로 30초가 지나면 버려지고, 30초 전에는 그대로다. 종료된 방송은 경로가 다시 나타나도 방송 중이 되지 않는다. |
| 종료 요청 | 소유자면 204와 종료, 비로그인 401·다른 사용자 403이고 상태 그대로. 준비 중에 종료하면 버려진다. 두 번 종료해도 204. |
| 시청 연결 | 방송 중일 때만 MediaMTX에 넘기고, 준비·종료는 409. 로그인은 필요 없다. |
| 섞인 목록 | 녹화 방송과 라이브 방송이 섞여도 정렬(녹화는 등록 시각, 라이브는 시작 시각)과 표시가 맞다. |
| 단위 | 제목 규칙(공백, 100자 경계, 한글·이모지 글자 수), 방송 번호 읽기(0, 앞자리 0, 숫자 아닌 글자, i64 범위), 한국 시간 표시, 카드 표시와 방송한 시간, 송출 화면 안내 문구 |

1단계 테스트 32개는 고치지 않고 그대로 통과한다(3단계에서는 위처럼 공용 도우미에만 로그인 쿠키를 붙였다). 2단계의 송출 키 단위 테스트는 송출 키와 함께 없어졌다.

### 6단계 결과 (2026-11-30)

- `cargo test`: 252개 모두 통과 (`RUSTFLAGS="-D warnings"`로 실행). 4단계의 229개에 상태 확인 `/healthz`(티켓 01) 4개, 앱용 접근 허용(CORS, 티켓 02) 6개, 앱의 서버 연결 모듈(티켓 06, 가짜 HTTP 서버로 목록·단건 읽기, 영상·WHEP·웹 주소, 꺼진 서버·500의 연결 실패 문구) 5개, 라이브 상태 확인 결과의 반영(티켓 07, 종료·삭제·그대로) 3개, 다운로드 페이지(티켓 09, OS별 링크·설치 안내·TestFlight 준비 중/링크/특수 문자) 5개를 더했다. 1~4단계 테스트는 고치지 않았다. 맥 앱을 서명·공증한 뒤 다운로드 페이지의 맥 설치 안내를 바꾸며 그 문구 테스트를 고쳤다(개수는 그대로).
- 배포·앱의 실제 확인 결과는 위 "6단계 구현 범위 → 테스트한 OS·아키텍처와 결과" 표에 있다. Windows 실행 확인만 남았다.
- 자동 배포: main 푸시로 "서버 배포"가 초록불로 끝나고 `/healthz`의 `version`이 새 커밋 해시로 바뀌었다. "앱 배포"가 Release `app-latest`에 세 파일(`chzzk-windows-x64.msi`, `chzzk-macos-arm64.dmg`, `chzzk-macos-x64.dmg`)을 올렸다. "iOS TestFlight"가 빌드를 올렸다(빌드 4를 아이폰에서 확인).
- 데스크톱 앱 (티켓 06): 맥에서 로컬 서버를 가리키는 앱(`CHZZK_APP_SERVER_URL=http://127.0.0.1:8006 dx serve --desktop --no-default-features --features app --fullstack false`)으로 확인했다. 목록에 녹화·종료 카드와 소유자·시각이 보였고, 녹화 방송이 앱 안에서 재생되며 20초 지점으로 건너뛰어졌다. "웹에서 열기"는 기본 브라우저에서 같은 방송 페이지를 열었다. 서버를 끄면 "서버에 연결할 수 없어요"와 "다시 시도"가 보였다.
- 다운로드 페이지 (티켓 09): 로컬 서버의 첫 화면 머리글 "앱 다운로드"를 눌러 `/download`로 갔다. 컴퓨터 폭과 휴대폰 폭(390px) 모두 OS별 버튼, 설치 안내, iOS "준비 중"이 한 화면 폭 안에 읽기 좋게 보였다.

### 결과 (2026-11-22, 4단계)

- `cargo test`: 229개 모두 통과 (`RUSTFLAGS="-D warnings"`로 실행). 1~3단계 테스트를 포함한다. `step-3` 태그 시점의 148개에, 3단계 회고에서 MediaMTX 경로 앞부분 단위 테스트 3개를, 4단계에서 후원 칸·주문서(티켓 01) 23개, 승인 확인(티켓 02) 14개, 승인 통지(티켓 04) 14개, 실패·취소·만료(티켓 03) 17개, 코드 리뷰 수정(승인 오류 뒤 조회, 늦은 확정, 실패 이유) 8개를 더했다. 1~3단계 테스트는 고치지 않았다. 진짜 토스 테스트 키로 확인하다 찾은 "카드 거절 뒤 결제 대기로 남던 문제"를 고치며 2개를 더했다.
- `curl` (가짜 토스로 확인): 진짜 토스 대신 작은 가짜 토스 서버(로컬에서만 띄움, `TOSS_API_URL`로 연결)와 빈 DB로 앱을 띄우고, 위 "화면을 거치지 않는 후원 요청"의 명령을 그대로 실행했다. 결제창에서 돌아오는 단계는 결과 화면이 부르는 승인 확인 API를 같은 값으로 직접 불러 대신했다. 적힌 응답이 그대로 나왔다.
  - 비로그인 401, 내 방송 400(`own_broadcast`), 1,050원 400(`amount_not_step`), 주문서 201
  - 금액 조작은 실패(`amount_mismatch`)가 되고, 가짜 토스에는 승인 요청이 가지 않았다. 확정된 주문서의 `amount`를 바꿔 다시 확인하면 주문서 금액(5,000원)의 확정 결과가 그대로 왔다.
  - 확정된 결제의 같은 승인 통지 두 번은 둘 다 200이고 합계는 1건 그대로였다. 본문 금액을 500,000원으로 부풀린 통지와 없는 결제 키의 통지도 200이고 합계는 그대로였다.
  - 티켓 04와 같은 순서(결제 대기 주문서에 통지를 먼저 두 번)도 다시 해 봤다. 합계가 한 건만 늘었다.
  - `TOSS_TEST_FAIL_CODE=REJECT_CARD_PAYMENT`로 다시 켜면 승인 요청에 `TossPayments-Test-Code` 헤더가 붙고 주문서가 실패(`REJECT_CARD_PAYMENT`)로 끝나 합계가 늘지 않았다.
- 직접 확인 (4단계, 진짜 토스 테스트 키)
  - 2026-11-22, 내 컴퓨터(`localhost:8081`)에서 사용자의 토스페이먼츠 테스트 키(`test_ck_`/`test_sk_`)로 진짜 결제창을 열어 사람이 확인했다. 방송자는 일반 창, 후원자는 시크릿 창이었다.
    - **성공**: 5,000원과 메시지로 결제 → "후원이 완료되었습니다", 방송의 후원 칸이 "총 5,000원 · 1건"이 됐다.
    - **취소**: 결제창을 닫음 → "결제를 취소했습니다", 주문서는 취소(`USER_CANCEL`), 합계는 그대로였다.
    - **실패**: `TOSS_TEST_FAIL_CODE=REJECT_CARD_PAYMENT`로 다시 켜고 결제 → "후원이 완료되지 않았어요"와 토스가 준 이유("한도초과 혹은 잔액부족으로 결제에 실패했습니다.")가 보였고, 주문서는 실패(`REJECT_CARD_PAYMENT`), 합계는 그대로였다.
    - **승인 통지 중복**: 위 성공 결제의 결제 키로 같은 통지를 `curl`로 두 번, 금액을 500,000원으로 부풀린 통지를 한 번 보냈다. 모두 200이었고, 서버는 매번 진짜 토스에 다시 조회했으며, 합계는 "5,000원 · 1건" 그대로였다.
    - 이 확인 중에 버그 하나를 찾아 고쳤다. 진짜 토스는 카드 거절 뒤 조회하면 결제 상태가 `IN_PROGRESS`인데, 처음에는 이것을 "아직 모름"으로 보고 결제 대기로 남겼다. 지금은 확실한 거절(4xx) 뒤의 `READY`·`IN_PROGRESS`를 실패로 본다(테스트 2개 추가).
    - **금액 조작**은 진짜 키로는 하지 않았고, 위 "`curl` (가짜 토스로 확인)"에서 확인했다. 진짜 토스 웹훅 등록(선택)도 하지 않았다.

### 3단계 결과 (2026-11-17)

- `cargo test`: 148개 모두 통과 (`RUSTFLAGS="-D warnings"`로 실행, `step-3` 태그 시점). 1·2단계 테스트를 포함한다.
- `curl`: 빈 DB로 띄운 앱에 위 "화면을 거치지 않는 요청으로 확인"의 명령을 그대로 실행해, 적힌 응답과 상태 코드(가입 201, 비로그인 401, 다른 사용자 403, 다른 사이트 `Origin` 403, 소유자 200·204, 로그아웃 뒤 401)가 나오는 것을 확인했다.
- 직접 확인 (3단계, 컴퓨터 브라우저)
  - 구현 중에 두 사용자를 `localhost`(소유자)와 `127.0.0.1`(다른 사용자)로 나눠 브라우저로 확인했다. 라이브 송출은 브라우저의 가짜 카메라 장치나 ffmpeg의 WHIP 송출로 대신했다.
  - 가입·로그인·로그아웃과 머리글 바뀜, 로그인 없이 `/new`·`/live/new`에 들어가면 로그인 화면으로 갔다가 로그인 뒤 돌아오는 것, 바깥 `next` 주소를 무시하는 것을 확인했다.
  - 로그인한 소유자가 송출하고 다른 창에서 시청한 뒤 상세 화면의 "방송 종료"로 끝냈다.
  - 소유자에게만 "제목 수정"·"삭제"가 보였다. 방송 중 제목 수정이 다른 사용자의 시청 화면에 약 4초 안에 반영됐다. 라이브 방송을 지우자 송출이 끊기고 시청 화면이 "방송을 찾을 수 없습니다"가 됐다. 녹화 방송을 지우자 주소와 영상 요청이 404가 되고 영상 파일이 사라졌다.
  - 댓글 쓰기, 내 댓글에만 보이는 "삭제", 비로그인 안내, 라이브 방송의 3초 갱신을 일반 창과 시크릿 창으로 확인했다.
  - 삭제 확인 창("정말 삭제할까요?")은 자동화 도구에서 확인 창 응답을 대신 넣어 확인했다.
  - 마지막으로 일반 창(사용자 A)과 시크릿 창(사용자 B)으로 위 "3단계" 확인 절차를 사람이 직접 따라 했다. 가입, 녹화 올리기, 제목 수정, 댓글, 다른 사용자에게 버튼이 안 보이는 것, 실제 삭제 확인 창과 삭제, 로그아웃 뒤 로그인 화면으로 가는 것까지 동작했다.
  - 3단계에서는 실제 휴대폰으로 다시 확인하지 않았다. 휴대폰 송출 흐름 자체는 2단계 결과(아래)에서 확인했고, 3단계에서 바뀐 것은 송출 전에 터널 주소에서 로그인하는 단계다.

### 2단계 결과 (2026-11-15)

- `cargo test`: 90개 모두 통과 (경고를 오류로 다루는 `RUSTFLAGS="-D warnings"`로 실행). 1단계 테스트 32개를 포함한다.
- 직접 확인 (2단계)
  - 구현 중에 컴퓨터 브라우저에서 진짜 카메라 대신 브라우저의 가짜 카메라 장치로 송출하고, 다른 브라우저 창에서 시청하며 확인했다.
  - `docker compose up -d`로 PostgreSQL과 MediaMTX가 함께 뜨는 것(`docker compose ps`), `dx serve --platform web --port 8090`으로 다른 포트에서 앱이 뜨는 것, `cloudflared tunnel --url http://localhost:8090`이 `https://…trycloudflare.com` 주소를 만들고 그 HTTPS 주소로 목록·송출 화면과 시작 API가 동작하는 것을 확인했다.
  - 실제 휴대폰으로 확인했다(같은 와이파이, `cloudflared` 터널 주소로 접속). 위 "2단계: 라이브 방송" 절차대로 진행했다.
    - 휴대폰에서 카메라·마이크 권한을 허용하고 송출을 시작했다. 컴퓨터의 "지금 라이브"에서 시청했다.
    - 카메라를 전환했고, "방송 종료"로 끝냈다.
    - 송출 중인 휴대폰 브라우저 탭을 닫으면 약 5초 뒤 목록에서 종료로 바뀌었다.
  - 휴대폰 권한 화면 설명은 각 브라우저의 일반적인 메뉴를 기준으로 썼다. 확인에 쓴 휴대폰 외의 기종·브라우저는 확인하지 않았다.

### 1단계 결과 (2026-11-12)

- `cargo test`: 32개 모두 통과
- 직접 확인: 로컬 서버에서 위 절차 1~8을 진행했다.
  - 등록·목록·상세·재생·건너뛰기가 동작했다. 10초 영상에서 7초 지점으로 이동했다.
  - 300MB 파일 업로드 중 진행률이 0%에서 100%까지 표시되고, 업로드 중 두 번째 클릭으로 방송이 두 번 생기지 않았다.
  - 텍스트 파일과 빈 제목은 화면에 이유가 나오며 거절됐다.
  - 서버를 다시 켠 뒤에도 목록과 재생이 그대로였다.
  - 휴대폰 폭(375px)에서 목록이 한 줄에 하나씩 놓였다.
  - 실제 휴대폰 기기로는 확인하지 않았다.
