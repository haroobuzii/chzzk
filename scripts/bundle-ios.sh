#!/usr/bin/env bash
# iOS 앱(녹화방송)을 빌드해 App Store 배포용으로 서명한 .ipa를 만들고, --upload면 TestFlight에 올린다.
# GitHub Actions(.github/workflows/ios-testflight.yml)가 부른다. Xcode가 있는 맥에서만 돈다.
#
#   scripts/bundle-ios.sh <빌드 번호> [--upload]
#
# 결과는 dist/chzzk-ios.ipa. 서버 주소는 CHZZK_APP_SERVER_URL(없으면 배포 서버 주소)로 빌드한다.
# 필요한 값(뜻과 만드는 법은 docs/desktop-release.md):
#   APPLE_TEAM_ID, APPLE_API_KEY_ID, APPLE_API_ISSUER_ID, APPLE_API_KEY_P8_BASE64,
#   APPLE_DISTRIBUTION_P12_BASE64, APPLE_DISTRIBUTION_P12_PASSWORD
#
# dx 0.7.10은 .app까지만 만들고 배포용 서명은 하지 않는다. 그래서 Info.plist 보충, 아이콘(asset catalog),
# 프로비저닝 프로필, 서명, .ipa 묶기는 이 스크립트가 한다.
set -euo pipefail

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ] || { [ "$#" -eq 2 ] && [ "$2" != --upload ]; }; then
  echo "사용법: $0 <빌드 번호> [--upload]" >&2
  exit 2
fi
build_number=$1
upload=${2:-}
if ! [[ "$build_number" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]]; then
  echo "빌드 번호는 숫자(점으로 세 마디까지)여야 한다: $build_number" >&2
  exit 2
fi

for name in APPLE_TEAM_ID APPLE_API_KEY_ID APPLE_API_ISSUER_ID APPLE_API_KEY_P8_BASE64 \
  APPLE_DISTRIBUTION_P12_BASE64 APPLE_DISTRIBUTION_P12_PASSWORD; do
  if [ -z "${!name:-}" ]; then
    echo "$name 값이 없다(docs/desktop-release.md)." >&2
    exit 1
  fi
done

cd "$(dirname "$0")/.."
root=$(pwd)
bundle_id=com.haroobuzii.chzzk
display_name=녹화방송
# 앱의 최소 iOS 버전. Rust 바이너리(IPHONEOS_DEPLOYMENT_TARGET)와 Info.plist(MinimumOSVersion)를 같게 둔다.
min_ios=15.0
bundle_dir=dist/ios-bundle
ipa=dist/chzzk-ios.ipa
rm -rf "$bundle_dir" "$ipa"
mkdir -p "$bundle_dir"

work=$(mktemp -d)
keychain="$work/signing.keychain-db"
cleanup() {
  security delete-keychain "$keychain" 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

# 1. 앱 빌드. app 기능만 켜서 서버는 빌드하지 않는다(docs/desktop-release.md). 서명은 아래에서 한다.
export IPHONEOS_DEPLOYMENT_TARGET=$min_ios
dx bundle --ios --release --no-default-features --features app \
  --package-types ios --out-dir "$bundle_dir"

apps=()
while IFS= read -r found; do
  apps+=("$found")
done < <(find "$bundle_dir" -maxdepth 1 -name "*.app")
if [ "${#apps[@]}" -ne 1 ]; then
  echo "$bundle_dir에서 .app을 하나만 찾아야 하는데 ${#apps[@]}개를 찾았다." >&2
  ls -la "$bundle_dir" >&2
  exit 1
fi
app=${apps[0]}
plist="$app/Info.plist"
exe="$app/$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$plist")"
echo "앱 번들: $app"

# 2. Info.plist 보충. dx 템플릿에 없는 키(빌드 번호, 수출 규정, 툴체인 정보)를 넣는다.
pb() { /usr/libexec/PlistBuddy -c "$1" "$plist"; }
set_key() { # set_key <키> <타입> <값>
  pb "Delete :$1" 2>/dev/null || true
  pb "Add :$1 $2 $3"
}
set_array() { # set_array <키> <타입> <값...>
  local key=$1 type=$2 i=0
  shift 2
  pb "Delete :$key" 2>/dev/null || true
  pb "Add :$key array"
  for value in "$@"; do
    pb "Add :$key:$i $type $value"
    i=$((i + 1))
  done
}

crate_version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$plist")
xcode_version=$(xcodebuild -version | awk 'NR == 1 { print $2 }')
xcode_build=$(xcodebuild -version | awk '/Build version/ { print $3 }')
IFS=. read -r xcode_major xcode_minor xcode_patch <<<"$xcode_version"
sdk_version=$(xcrun --sdk iphoneos --show-sdk-version)
sdk_build=$(xcrun --sdk iphoneos --show-sdk-build-version)

set_key CFBundleDisplayName string "$display_name"
set_key CFBundleName string "$display_name"
set_key CFBundleShortVersionString string "$crate_version"
set_key CFBundleVersion string "$build_number"
set_key CFBundlePackageType string APPL
set_key CFBundleInfoDictionaryVersion string 6.0
set_key MinimumOSVersion string "$min_ios"
# HTTPS만 쓰므로 수출 규정 질문을 면제로 답해 둔다(빌드마다 묻지 않게).
set_key ITSAppUsesNonExemptEncryption bool false
# 아이폰 전용. 아이패드에서는 아이폰 앱으로 돈다(아이패드 전용 아이콘·멀티태스킹 조건을 피한다).
set_array UIDeviceFamily integer 1
set_array CFBundleSupportedPlatforms string iPhoneOS
pb "Delete :UISupportedInterfaceOrientations~ipad" 2>/dev/null || true
# dx 템플릿은 없는 LaunchScreen 스토리보드를 가리킨다. iOS 14부터 되는 빈 UILaunchScreen으로 바꾼다.
pb "Delete :UILaunchStoryboardName" 2>/dev/null || true
pb "Delete :UILaunchScreen" 2>/dev/null || true
pb "Add :UILaunchScreen dict"
# Xcode가 넣는 빌드 환경 정보. App Store는 이것으로 SDK·Xcode 버전 요건을 확인한다.
set_key DTPlatformName string iphoneos
set_key DTPlatformVersion string "$sdk_version"
set_key DTPlatformBuild string "$sdk_build"
set_key DTSDKName string "iphoneos$sdk_version"
set_key DTSDKBuild string "$sdk_build"
set_key DTXcode string "$(printf '%d%d%d' "$xcode_major" "${xcode_minor:-0}" "${xcode_patch:-0}")"
set_key DTXcodeBuild string "$xcode_build"
set_key DTCompiler string com.apple.compilers.llvm.clang.1_0
set_key BuildMachineOSBuild string "$(sw_vers -buildVersion)"

# 3. 앱 아이콘. ios/Assets.xcassets(1024 한 장)를 actool이 크기별로 만들어 앱에 넣는다.
xcrun actool "$root/ios/Assets.xcassets" --compile "$app" --platform iphoneos \
  --minimum-deployment-target "$min_ios" --target-device iphone --app-icon AppIcon \
  --output-partial-info-plist "$work/icons.plist" --output-format human-readable-text \
  --errors --warnings
pb "Merge $work/icons.plist"

echo "바이너리 최소 iOS 버전:"
otool -l "$exe" | grep -A4 LC_BUILD_VERSION | grep -E "minos|sdk"

# 4. 서명 준비: 임시 키체인에 Apple Distribution 인증서를 넣는다.
keychain_password=$(openssl rand -hex 16)
security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
printf '%s' "$APPLE_DISTRIBUTION_P12_BASE64" | base64 --decode >"$work/dist.p12"
security import "$work/dist.p12" -k "$keychain" -P "$APPLE_DISTRIBUTION_P12_PASSWORD" \
  -T /usr/bin/codesign >/dev/null
# Apple Distribution 인증서를 낸 중간 인증서(WWDR G3). 러너에 없을 수 있어 함께 넣는다.
curl -fsSL https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer -o "$work/wwdr-g3.cer"
security import "$work/wwdr-g3.cer" -k "$keychain" >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$keychain_password" \
  "$keychain" >/dev/null
# shellcheck disable=SC2046 # 기존 키체인 목록을 낱낱의 인자로 넘긴다.
security list-keychains -d user -s "$keychain" $(security list-keychains -d user | tr -d '"')

# p12 안의 인증서로 서명할 신원(SHA-1)을 정하고, App Store Connect에서 프로필을 받는다.
/usr/bin/openssl pkcs12 -in "$work/dist.p12" -passin env:APPLE_DISTRIBUTION_P12_PASSWORD \
  -clcerts -nokeys | /usr/bin/openssl x509 -outform DER -out "$work/dist.der"
identity=$(/usr/bin/openssl x509 -inform DER -in "$work/dist.der" -noout -fingerprint -sha1 \
  | sed 's/.*=//; s/://g')
mkdir -p "$work/private_keys"
printf '%s' "$APPLE_API_KEY_P8_BASE64" | base64 --decode \
  >"$work/private_keys/AuthKey_$APPLE_API_KEY_ID.p8"
export APPLE_API_KEY_PATH="$work/private_keys/AuthKey_$APPLE_API_KEY_ID.p8"
python3 "$root/scripts/asc.py" profile --bundle-id "$bundle_id" --cert "$work/dist.der" \
  --out "$work/app.mobileprovision"

security cms -D -i "$work/app.mobileprovision" >"$work/profile.plist"
/usr/libexec/PlistBuddy -x -c "Print :Entitlements" "$work/profile.plist" >"$work/entitlements.plist"
profile_team=$(/usr/libexec/PlistBuddy -c "Print :TeamIdentifier:0" "$work/profile.plist")
if [ "$profile_team" != "$APPLE_TEAM_ID" ]; then
  echo "프로필의 팀($profile_team)이 APPLE_TEAM_ID와 다르다." >&2
  exit 1
fi

# 5. 프로필을 넣고 서명한다.
cp "$work/app.mobileprovision" "$app/embedded.mobileprovision"
codesign --force --sign "$identity" --keychain "$keychain" \
  --entitlements "$work/entitlements.plist" --generate-entitlement-der "$app"
codesign --verify --deep --strict --verbose=2 "$app"
if ! codesign -dv "$app" 2>&1 | grep -q "^TeamIdentifier=$APPLE_TEAM_ID\$"; then
  echo "앱이 우리 팀 인증서로 서명되지 않았다." >&2
  exit 1
fi

# 6. .ipa로 묶는다(Payload/<앱>.app을 zip).
mkdir -p "$work/ipa/Payload"
ditto "$app" "$work/ipa/Payload/$(basename "$app")"
(cd "$work/ipa" && zip -qry "$root/$ipa" Payload)
echo "만들었다: $ipa ($(du -h "$ipa" | cut -f1)), 버전 $crate_version ($build_number)"

# 7. TestFlight에 올린다. altool은 API_PRIVATE_KEYS_DIR에서 AuthKey_<키 ID>.p8을 찾는다.
if [ "$upload" = --upload ]; then
  API_PRIVATE_KEYS_DIR="$work/private_keys" xcrun altool --upload-app --type ios --file "$ipa" \
    --apiKey "$APPLE_API_KEY_ID" --apiIssuer "$APPLE_API_ISSUER_ID" --output-format normal
  echo "TestFlight에 올렸다: 빌드 $crate_version ($build_number). App Store Connect에서 처리가 끝나면 보인다."
fi
