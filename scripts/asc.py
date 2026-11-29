#!/usr/bin/env python3
"""App Store Connect API로 iOS 배포 서명에 필요한 것을 받아 온다. 표준 라이브러리와 openssl만 쓴다.

    asc.py profile --bundle-id com.haroobuzii.chzzk --cert dist.der --out app.mobileprovision
        App Store 프로비저닝 프로필을 찾아(없으면 만들어) 파일로 쓴다. 인증서(DER)는 이미
        App Store Connect에 있는 Apple Distribution 인증서여야 한다.
    asc.py create-cert --csr dist.csr --out dist.cer
        CSR로 Apple Distribution 인증서를 새로 만든다(처음 한 번만. docs/desktop-release.md).

API 키는 환경 변수 APPLE_API_KEY_ID, APPLE_API_ISSUER_ID, APPLE_API_KEY_PATH(.p8 파일 경로)로 받는다.
키 값과 응답 속 인증서·프로필 내용은 출력하지 않는다.
"""

import argparse
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.appstoreconnect.apple.com/v1"


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_ecdsa_to_raw(sig: bytes) -> bytes:
    """openssl이 내는 DER(SEQUENCE{INTEGER r, INTEGER s}) 서명을 JWT ES256의 r||s(64바이트)로 바꾼다."""
    if sig[0] != 0x30:
        raise ValueError("ECDSA 서명 형식이 아니다")
    i = 2 if sig[1] < 0x80 else 2 + (sig[1] & 0x7F)
    parts = []
    for _ in range(2):
        if sig[i] != 0x02:
            raise ValueError("ECDSA 서명 형식이 아니다")
        length = sig[i + 1]
        value = sig[i + 2 : i + 2 + length].lstrip(b"\x00")
        parts.append(value.rjust(32, b"\x00"))
        i += 2 + length
    return parts[0] + parts[1]


def make_token() -> str:
    key_id = os.environ["APPLE_API_KEY_ID"]
    issuer = os.environ["APPLE_API_ISSUER_ID"]
    key_path = os.environ["APPLE_API_KEY_PATH"]
    now = int(time.time())
    header = b64url(json.dumps({"alg": "ES256", "kid": key_id, "typ": "JWT"}).encode())
    payload = b64url(
        json.dumps(
            {"iss": issuer, "iat": now, "exp": now + 15 * 60, "aud": "appstoreconnect-v1"}
        ).encode()
    )
    signing_input = f"{header}.{payload}".encode()
    der = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", key_path],
        input=signing_input,
        capture_output=True,
        check=True,
    ).stdout
    return f"{header}.{payload}.{b64url(der_ecdsa_to_raw(der))}"


class Api:
    def __init__(self):
        self.token = make_token()

    def call(self, method, path, body=None):
        url = path if path.startswith("https://") else API + path
        data = json.dumps(body).encode() if body is not None else None
        request = urllib.request.Request(url, data=data, method=method)
        request.add_header("Authorization", f"Bearer {self.token}")
        if data is not None:
            request.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(request) as response:
                text = response.read()
        except urllib.error.HTTPError as error:
            detail = error.read().decode(errors="replace")
            sys.exit(f"App Store Connect API {method} {path} 실패({error.code}): {detail}")
        return json.loads(text) if text else None

    def list(self, path, **query):
        """페이지를 따라가며 모든 항목을 모은다."""
        items = []
        url = path + ("?" + urllib.parse.urlencode(query) if query else "")
        while url:
            page = self.call("GET", url)
            items.extend(page["data"])
            url = page.get("links", {}).get("next")
        return items


def find_bundle_id(api, identifier):
    for item in api.list("/bundleIds", **{"filter[identifier]": identifier, "limit": 200}):
        attrs = item["attributes"]
        if attrs["identifier"] == identifier and attrs["platform"] in ("IOS", "UNIVERSAL"):
            return item["id"]
    sys.exit(
        f"App ID {identifier}가 없다. developer.apple.com의 Identifiers에서 먼저 등록한다"
        "(docs/desktop-release.md)."
    )


def find_certificate(api, cert_der):
    for item in api.list(
        "/certificates", **{"filter[certificateType]": "DISTRIBUTION", "limit": 200}
    ):
        content = item["attributes"].get("certificateContent")
        if content and base64.b64decode(content) == cert_der:
            return item["id"], item["attributes"]["serialNumber"]
    sys.exit(
        "서명 인증서가 App Store Connect의 Apple Distribution 인증서 목록에 없다"
        "(만료되었거나 폐기되었을 수 있다. docs/desktop-release.md)."
    )


def cmd_profile(args):
    api = Api()
    with open(args.cert, "rb") as f:
        cert_der = f.read()
    bundle_id = find_bundle_id(api, args.bundle_id)
    cert_id, serial = find_certificate(api, cert_der)
    # 인증서가 바뀌면 이름도 바뀌어 새 프로필을 만든다.
    name = f"{args.bundle_id} App Store CI {serial[-8:]}"

    content = None
    for item in api.list(
        "/profiles",
        **{"filter[name]": name, "filter[profileType]": "IOS_APP_STORE", "limit": 200},
    ):
        attrs = item["attributes"]
        if attrs["name"] != name:
            continue
        if attrs["profileState"] == "ACTIVE" and content is None:
            content = attrs["profileContent"]
            print(f"프로필을 다시 쓴다: {name}")
        else:
            # 만료되었거나(INVALID) 겹친 프로필은 지운다.
            api.call("DELETE", f"/profiles/{item['id']}")
            print(f"쓸 수 없는 프로필을 지웠다: {name} ({attrs['profileState']})")

    if content is None:
        created = api.call(
            "POST",
            "/profiles",
            {
                "data": {
                    "type": "profiles",
                    "attributes": {"name": name, "profileType": "IOS_APP_STORE"},
                    "relationships": {
                        "bundleId": {"data": {"type": "bundleIds", "id": bundle_id}},
                        "certificates": {"data": [{"type": "certificates", "id": cert_id}]},
                    },
                }
            },
        )
        content = created["data"]["attributes"]["profileContent"]
        print(f"프로필을 새로 만들었다: {name}")

    with open(args.out, "wb") as f:
        f.write(base64.b64decode(content))


def cmd_create_cert(args):
    api = Api()
    with open(args.csr) as f:
        csr = f.read()
    created = api.call(
        "POST",
        "/certificates",
        {
            "data": {
                "type": "certificates",
                "attributes": {"certificateType": "DISTRIBUTION", "csrContent": csr},
            }
        },
    )
    attrs = created["data"]["attributes"]
    with open(args.out, "wb") as f:
        f.write(base64.b64decode(attrs["certificateContent"]))
    print(f"Apple Distribution 인증서를 만들었다(만료 {attrs['expirationDate']}).")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(required=True)

    profile = sub.add_parser("profile")
    profile.add_argument("--bundle-id", required=True)
    profile.add_argument("--cert", required=True, help="서명 인증서(DER)")
    profile.add_argument("--out", required=True)
    profile.set_defaults(run=cmd_profile)

    cert = sub.add_parser("create-cert")
    cert.add_argument("--csr", required=True, help="PEM CSR")
    cert.add_argument("--out", required=True, help="인증서(DER)를 쓸 곳")
    cert.set_defaults(run=cmd_create_cert)

    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
