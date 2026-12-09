# ztk-chromium

The Chromium engine of `ztk::webview`, as a package of `ztk get`.

ztk shows web pages with the webview of the system: WebKitGTK on Linux, WKWebView on macOS and iOS, and WebView2 on Windows. This package gives the same engine on each desktop system: Chromium, through CEF (the Chromium Embedded Framework). It is large, about 150 MB for each system, so it is not in the `ztk` program. An app gets it once, into the cache of the user:

```sh
ztk get chromium
```

The design is in [beetlebugorg/ztk#1871](https://github.com/beetlebugorg/ztk/issues/1871).

## What a release has

Each release `vVERSION` has, for each target, the zip of one folder in gzip: `ztk-runtime-VERSION-TARGET.gz`. The targets are `x86_64-linux`, `aarch64-linux`, `x86_64-macos`, `aarch64-macos`, and `x86_64-windows`. The folder has:

- `package.json`: the name, the version, the version of the ABI of ztk, the target, the versions of CEF and Chromium, and the programs that must be executable;
- the library of CEF, its helper programs, and its resources;
- `include/`: the C headers of CEF;
- `licenses/`: the license of CEF, and the licenses of Chromium and its parts (`CREDITS.html`).

`ztk-runtimes-VERSION.json` lists the files with their size and SHA-256, and `ztk-runtimes-VERSION.json.sig` signs the list with the key of the runtimes of ztk. `ztk get` installs a file only when the signature and the SHA-256 check.

The version of the package is the version of CEF with no build part: CEF `156.0.34+g69a489b+chromium-156.0.8078.129` is the package `156.0.34`.

## How a release is made

The workflow `release` runs on a request with a version of CEF. It downloads the minimal distribution of CEF of each target from the builds of CEF, packs it with `tools/pack.tcl`, signs the manifest, and publishes the release. Nobody builds Chromium here.

## License

The code of this repository has the BSD 2-Clause license (`LICENSE`). CEF has a BSD license, and Chromium has a BSD license with many third-party licenses: each package has all of them in `licenses/`.
