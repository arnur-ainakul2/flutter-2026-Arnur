# Release artefacts

Everything in this folder is produced by a build and is **not** committed
(`.gitignore` keeps only this README). The installable APK is attached to the
GitHub Release instead.

Expected layout after `tool/make_release.ps1`:

```text
releases/
  1.0.1+2/
    app-arm64-v8a-release.apk   # the file a phone installs
    app-armeabi-v7a-release.apk
    app-x86_64-release.apk
    symbols/                    # per-build, needed by flutter symbolize
```

The `.aab` for Play lives in `build/app/outputs/bundle/release/`; it cannot be
installed directly.
