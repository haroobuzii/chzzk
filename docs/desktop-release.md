# 데스크톱 앱 배포(녹화방송)

main에 올리면 `.github/workflows/app-release.yml`이 Windows·맥 설치 파일을 만들어 GitHub Release `app-latest`에 덮어 올리고, `.github/workflows/ios-testflight.yml`이 iOS 앱을 TestFlight에 올린다(아래 "iOS 앱"). 결정 배경은 ADR 0009·0010, 조사 메모는 `docs/deploy-notes.md` 5~7장이다.

## 무엇이 어디에 올라가나

| 러너 | 파일 | 다운로드 주소 |
| --- | --- | --- |
| `windows-latest`(x64) | `chzzk-windows-x64.msi` | `https://github.com/haroobuzii/chzzk/releases/download/app-latest/chzzk-windows-x64.msi` |
| `macos-15`(arm64) | `chzzk-macos-arm64.dmg` | `.../releases/download/app-latest/chzzk-macos-arm64.dmg` |
| `macos-15-intel`(x64) | `chzzk-macos-x64.dmg` | `.../releases/download/app-latest/chzzk-macos-x64.dmg` |

- CI와 같은 검사·테스트(`ci.yml`)가 통과해야 묶기를 시작한다. 도는 중인 실행은 새 푸시가 와도 끊지 않는다.
- 세 파일이 모두 만들어졌을 때만 Release를 바꾼다. 태그 `app-latest`는 그때의 main 커밋으로 옮긴다.
- 앱이 부르는 서버는 `https://chzzk.haroobuzii.com`이다(`CHZZK_APP_SERVER_URL`).
- `workflow_dispatch`로 손으로도 돌릴 수 있다.

## 내 컴퓨터에서 같은 파일 만들기

```sh
scripts/bundle-app.sh dmg chzzk-macos-arm64.dmg   # 결과: dist/chzzk-macos-arm64.dmg
```

CI도 이 스크립트를 그대로 부른다. dx 0.7.10이 필요하다(`cargo binstall dioxus-cli@0.7.10`). 스크립트는 `.dmg` 안 앱 이름이 "녹화방송"인지와 서명이 유효한지 확인한다.

## 앱만 빌드하는 방법(서버는 빌드하지 않는다)

dx는 `dioxus` 의존성이나 고른 기능 목록에 `dioxus/fullstack`이 바로 적혀 있으면 서버도 함께 빌드한다(dx 0.7.10 `BuildRequest::fullstack_feature_enabled`). 그래서 `Cargo.toml`에서

- `dioxus` 의존성에서 `fullstack`을 빼고 `web`·`server` 기능이 켠다. `dx serve`와 `dx bundle --web`은 전처럼 서버까지 빌드한다.
- `app` 기능은 `app-fullstack`을 거쳐 fullstack을 켠다. 공유 화면 코드가 서버 함수 타입을 쓰므로 fullstack 자체는 필요하지만, dx는 한 단계 아래는 보지 않아 앱만 빌드한다.

## 앱 이름

`Dioxus.toml`의 `[bundle.macos] bundle_name = "녹화방송"`이 맥 `.app` 이름과 `CFBundleName`·`CFBundleDisplayName`이 된다. 실행 파일(`chzzk`)과 번들 ID(`com.haroobuzii.chzzk`)는 ASCII 그대로다.

Windows 설치 프로그램(MSI)의 제품 이름은 dx가 크레이트 이름에서 만든 `Chzzk`다. dx 기본 WiX 템플릿이 코드페이지 1252라 한글 이름을 넣으려면 템플릿을 따로 만들어야 한다. 앱 창 제목은 "녹화방송"이다.

## 맥 서명·공증

Secrets 여섯 개가 **모두** 있으면 Developer ID로 서명하고 공증한다. 하나라도 없으면 ad-hoc 서명만 한 앱을 만들고 실행 로그에 알림(notice)을 남긴다. ad-hoc 앱은 처음 열 때 막히므로 **시스템 설정 → 개인정보 보호 및 보안 → 그래도 열기**를 눌러야 한다.

| Secret 이름 | 넣을 값 |
| --- | --- |
| `APPLE_CERTIFICATE_P12_BASE64` | "Developer ID Application" 인증서와 개인 키를 내보낸 `.p12` 파일을 base64로 바꾼 것(`base64 -i cert.p12 \| pbcopy`) |
| `APPLE_CERTIFICATE_PASSWORD` | `.p12`를 내보낼 때 정한 암호 |
| `APPLE_TEAM_ID` | Apple 개발자 계정의 팀 ID(10자). 서명한 앱의 팀이 이것과 같은지 확인한다 |
| `APPLE_API_KEY_ID` | App Store Connect API 키의 Key ID |
| `APPLE_API_ISSUER_ID` | App Store Connect API 키의 Issuer ID |
| `APPLE_API_KEY_P8_BASE64` | 내려받은 `AuthKey_<KeyID>.p8`을 base64로 바꾼 것 |

- 값은 GitHub Secrets에만 넣는다. 이 저장소나 로그에 남기지 않는다.
- App Store Connect API 키는 iOS TestFlight 업로드와 같이 쓴다. 공증만이면 "Developer"로 되지만, iOS 프로필을 만들려면 "App Manager" 이상이어야 한다.
- 스크립트는 이 값을 dx가 읽는 이름(`APPLE_CERTIFICATE`, `APPLE_API_KEY`, `APPLE_API_ISSUER`, `APPLE_API_KEY_PATH`)으로 바꿔 넘긴다. dx가 `.app`과 `.dmg`를 hardened runtime으로 서명하고 `notarytool`로 공증한 뒤 staple한다.
- 서명했을 때는 팀 ID, `spctl`(Gatekeeper), `stapler validate`까지 확인하고, 하나라도 안 맞으면 실패한다.

## Windows

서명하지 않는다(ADR 0010). 처음 실행하면 SmartScreen이 막으므로 **추가 정보 → 실행**을 누른다. WiX는 dx가 알아서 내려받는다.

## iOS 앱(TestFlight)

main에 올리면 `.github/workflows/ios-testflight.yml`이 iOS 앱을 빌드·서명해 TestFlight에 새 빌드로 올린다. 손으로는 `workflow_dispatch`로 돌린다. 아래 Secrets가 하나라도 없으면 알림(notice)만 남기고 건너뛴다.

- 버전은 `Cargo.toml`의 `version`(`CFBundleShortVersionString`), 빌드 번호는 이 워크플로의 실행 번호(`github.run_number`, `CFBundleVersion`)다. 워크플로 파일 이름을 바꾸면 실행 번호가 1부터 다시 시작하므로 바꾸지 않는다.
- 러너는 `macos-15`이고, 깔린 Xcode 중 가장 새 정식 버전을 고른다(App Store가 최신 SDK를 요구한다).
- `scripts/bundle-ios.sh`가 다음을 한다. dx 0.7.10은 `.app`까지만 만들고 배포용 서명·`.ipa`는 해 주지 않기 때문이다.
  1. `dx bundle --ios --features app --package-types ios`로 `.app`을 만든다(서버는 빌드하지 않는다).
  2. Info.plist를 보충한다: 이름 "녹화방송", 빌드 번호, `ITSAppUsesNonExemptEncryption=false`(HTTPS만 써서 수출 규정 면제), 아이폰 전용, 빈 `UILaunchScreen`, 최소 iOS 15.0, Xcode가 넣는 `DT*` 빌드 환경 키.
  3. `ios/Assets.xcassets`(1024×1024 아이콘 한 장)를 `actool`로 컴파일해 넣는다.
  4. `scripts/asc.py`가 App Store Connect API로 App Store 프로비저닝 프로필을 찾거나 만든다(이름 `com.haroobuzii.chzzk App Store CI <인증서 일련번호 끝 8자리>`). 프로필은 저장해 두지 않으므로 만료돼도 다음 실행이 새로 만든다.
  5. 프로필의 entitlements로 Apple Distribution 인증서 서명을 하고 `.ipa`로 묶어 `xcrun altool --upload-app`으로 올린다.
- 올린 뒤 App Store Connect가 처리(보통 10~30분)를 마쳐야 TestFlight에 보인다.

| Secret 이름 | 넣을 값 |
| --- | --- |
| `APPLE_TEAM_ID`, `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`, `APPLE_API_KEY_P8_BASE64` | 맥 서명·공증과 같은 값. API 키 역할은 App Manager 이상(프로필 만들기·업로드) |
| `APPLE_DISTRIBUTION_P12_BASE64` | "Apple Distribution" 인증서와 개인 키를 담은 `.p12`를 base64로 바꾼 것. 맥의 Developer ID 인증서로는 App Store에 올릴 수 없어 따로 둔다 |
| `APPLE_DISTRIBUTION_P12_PASSWORD` | 그 `.p12`의 암호 |

Apple Distribution 인증서는 1년마다 만료된다(팀당 최대 3개). 지금 인증서는 2026-11-29에 API로 만들었고 2027-11-29에 만료된다. 새로 만들 때는

1. 내 컴퓨터에서 키와 CSR을 만든다(저장소 밖, 예: `~/.chzzk-apple`):
   `openssl req -new -newkey rsa:2048 -nodes -keyout dist.key -out dist.csr -subj "/CN=chzzk CI/C=KR"`
2. developer.apple.com → Certificates, Identifiers & Profiles → Certificates → **+** → **Apple Distribution** → Continue → `dist.csr` 올리기 → Download(`distribution.cer`). API 키 값을 가지고 있으면 대신 `scripts/asc.py create-cert --csr dist.csr --out distribution.cer`(환경 변수는 스크립트 머리말)로 만들어도 된다.
3. `.p12`로 묶는다(macOS 기본 `/usr/bin/openssl`을 쓴다. 키체인이 읽는 형식이다):
   `/usr/bin/openssl x509 -inform DER -in distribution.cer -out dist.pem && /usr/bin/openssl pkcs12 -export -inkey dist.key -in dist.pem -out dist.p12`
4. `base64 -i dist.p12 | gh secret set APPLE_DISTRIBUTION_P12_BASE64`, 암호는 `gh secret set APPLE_DISTRIBUTION_P12_PASSWORD`로 넣는다.

옛 인증서로 만든 프로필은 다음 실행이 인증서 이름이 바뀐 새 프로필을 만들므로 손댈 필요가 없다.

### TestFlight 공개 링크

App Store Connect → 앱 "녹화방송" → TestFlight → 외부 테스트 그룹을 만들고 빌드를 넣으면 첫 빌드는 베타 앱 심사를 받는다. 심사가 끝나면 그룹의 **공개 링크**를 켜고, 그 주소를 배포 서버 `.env`의 `TESTFLIGHT_URL`에 넣고 서버를 다시 띄운다(다운로드 페이지에 "TestFlight에서 설치"가 나온다).
