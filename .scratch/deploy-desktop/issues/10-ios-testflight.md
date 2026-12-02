# 10: iOS 앱 TestFlight ✋

**What to build:** main에 푸시하면 iOS 앱이 빌드·서명되어 TestFlight에 새 빌드로 올라가고, 아이폰 사용자가 공개 링크로 설치한다.

- 06의 앱 코드를 iOS로 빌드(같은 화면, 녹화 재생, 라이브는 되면 시청 아니면 웹 안내).
- macos 러너에서 서명(배포 인증서·프로비저닝 프로필)하고 App Store Connect API 키로 업로드.
- 빌드 번호는 실행 번호로 자동 증가.
- Secrets가 없으면 이 작업을 건너뛴다.
- 사용자와 함께: Apple 개발자 승인 확인, App Store Connect 앱 등록, API 키 만들기, 외부 테스트 그룹과 공개 링크, 수출 규정 답변. Secrets 등록은 묻고 진행.
- 공개 링크를 다운로드 페이지 설정 값에 넣는다.

**Blocked by:** 06, Apple 개발자 승인

**Status:** done

- [x] 푸시 후 TestFlight에 새 빌드가 보인다. (t10-ios 시험 실행에서 빌드 0.1.0 (0.1)이 올라가 처리 상태 VALID. main 푸시 경로도 확인: 2026-11-29~30 main 푸시마다 "iOS TestFlight" 성공, 빌드 4(`26c1da1`)를 아이폰에 설치)
- [ ] 공개 링크로 아이폰에 설치해 목록·녹화 재생이 된다(사람 확인). (일부 확인: TestFlight 내부 그룹으로 빌드 4를 설치해 목록이 화면 폭에 맞고 상세에 녹화 재생 버튼·"웹에서 열기"가 보임, manual-checks.md. 공개 링크 설치는 베타 앱 심사 뒤)
- [x] 다운로드 페이지에 TestFlight 링크가 나온다. (2026-12-02 베타 앱 심사 통과, 공개 링크 `https://testflight.apple.com/join/8cMkaXQq`를 서버 `.env`의 `TESTFLIGHT_URL`에 넣고 `/download`에서 확인)

**구현 메모**
- 워크플로 `.github/workflows/ios-testflight.yml`(main 푸시·수동 실행, Secrets 없으면 notice 후 건너뜀), 스크립트 `scripts/bundle-ios.sh`, API 도우미 `scripts/asc.py`(표준 라이브러리 + openssl), 아이콘 `ios/Assets.xcassets`, 설명 `docs/desktop-release.md` "iOS 앱(TestFlight)".
- dx 0.7.10 `dx bundle --ios`는 `.app`만 만들고 배포 서명·`.ipa`는 못 한다(`--codesign`은 개발용 프로필만 찾는다). 그래서 Info.plist 보충(빌드 번호, 수출 규정 면제, 아이폰 전용, UILaunchScreen, DT* 키), actool 아이콘, 프로필 내장, 서명, Payload zip, `altool --upload-app`을 스크립트가 한다.
- 서명: 오래 쓰는 Apple Distribution 인증서(.p12)를 Secret으로 두고, App Store 프로필은 실행마다 API로 찾거나 만든다. App Manager 역할 API 키로 인증서·프로필 생성이 된다. 인증서는 임시 워크플로가 러너에서 키를 만들어 API로 발급하고, 로컬 전송용 인증서로 암호화해 돌려받았다(아티팩트는 받은 뒤 지움). p12는 `~/.chzzk-apple/dist/`에 있다.
- 시험 실행: Xcode 26.3(iOS SDK 26.2), 바이너리 minos 15.0, `.ipa` 3.1 MB, 업로드 경고 1개(2027년 4월부터 iOS 27 SDK 필요 — 러너의 최신 Xcode를 고르므로 그때 이미지가 갖추면 따라간다).
- 시험 빌드 번호는 `0.1`(main 실행 번호와 겹치지 않게). main에서는 `github.run_number`. 버전은 Cargo.toml의 0.1.0.
- Secrets 없을 때 건너뛰기 확인: 실행 46279901601에서 notice만 남기고 ci·testflight 작업이 건너뛰어졌다.
