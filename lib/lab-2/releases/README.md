# Releases

Two signed, obfuscated arm64 APKs, one per GitHub Release (R4, R44). The tags
are `lab2-v1.0.0` and `lab2-v1.0.1` because the repository's plain `v1.0.1`
tag already belongs to Practice 14. Both were built from the final source — the
World Bank catalogue, the trip cache and the token rules — so `1.0.0` and
`1.0.1` differ only by version code/name. The `1.0.1` APK is the one to install.

| Version | Build | File | Size | SHA-256 |
|---|---|---|---|---|
| 1.0.0 | 1 | `v1.0.0/tripbook-1.0.0-arm64-v8a.apk` | 18,629,954 B | `47408C76148C545CB86A01770081C0EC709B82D6915D3B241EF875BB03BD3C2D` |
| 1.0.1 | 2 | `v1.0.1/tripbook-1.0.1-arm64-v8a.apk` | 18,629,958 B | `2761A13D842E911FE2EC4392C1B3EAF32377B48E886FDAD1E3F66698F4FA7350` |

## What is inside

- `applicationId`: `kz.arnur.tripbook`
- `versionName` / `versionCode`: `1.0.0` / `1`, `1.0.1` / `2`
- `compileSdk` 36, min/target from Flutter 3.47.3
- Release build: `--release --split-per-abi --obfuscate
  --split-debug-info=releases/vX/symbols --dart-define-from-file=env/prod.json`
- Signed with the upload key described in
  [`../docs/signing.txt`](../docs/signing.txt):
  `CN=Arnur Ainakul, OU=Mobile, O=Arnur, L=Almaty, ST=Almaty, C=KZ`,
  certificate SHA-256
  `04378fb25bcd44f44eb76934e6eabb81d7b4b41c991e06493452c4c331191fe6`.
- The matching `symbols/` directory holds the three ABI symbol files for
  `flutter symbolize`; the X86_64 APK used for emulator screenshots is not
  attached to the release.

## Install

```bash
adb install -r tripbook-1.0.1-arm64-v8a.apk
```

A phone must allow installation from the file manager or `adb`; the APK is
arm64-v8a only. Sign in with any email and an 8+ character password;
`wrongpass` shows the 401 path.

## Verify

```bash
sha256sum tripbook-1.0.1-arm64-v8a.apk
apksigner verify --print-certs tripbook-1.0.1-arm64-v8a.apk
```
