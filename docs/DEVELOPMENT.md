# Development

## Prerequisites

| Tool | Version | Notes |
| --- | --- | --- |
| Blood | `0.0.28` (pinned in `workspace.blood`) | compiler, linter and test runner |
| Clang | ≥ 16 | required by the Blood toolchain |
| glibc | ≥ 2.34 | Linux x86-64 runtime and packaging target |

Install Blood:

```bash
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

The workspace pins `toolchain: "0.0.28"`; Blood downloads the pinned compiler
automatically when it is missing. On CPUs older than Haswell/Zen set
`BLOOD_CPU=generic` before compiling so the produced binaries run.

## Repository layout

```
.
├── workspace.blood              # workspace root, toolchain pin, members, grants
├── package.lock                 # locked Blood package dependencies
├── Makefile                     # build / check / lint / test / package
├── packaging/                   # systemd unit, man page, Arch PKGBUILD template
├── scripts/package.sh           # builds tarball, .deb, .rpm, Arch package, sums
├── apps/blood-rose/             # CLI, HTTP server, embedded UI (package blood_rose)
│   ├── main.blood
│   ├── server.blood
│   ├── ui.blood
│   └── package.blood
├── libs/rose-core/              # analyzer core (package rose_core)
│   ├── model.blood  pcap.blood  net.blood  flow.blood
│   ├── config.blood timefmt.blood store.blood query.blood export.blood
│   └── package.blood
├── testdata/                    # sample captures (starcalc, tip-toe-flow, dump)
├── assets/                      # banner and UI screenshots
├── docs/                        # architecture / configuration / development / porting
└── .github/workflows/           # ci.yml and release.yml
```

Run every `blood` command from the workspace root so `workspace.blood` and
member manifests are discovered.

## Inner loop

```bash
blood check libs/rose-core --json
blood check apps/blood-rose --json
blood lint libs/rose-core
blood lint apps/blood-rose
```

`blood test` runs every `test "..."` block in the package:

```bash
blood test libs/rose-core      # pcap/net/flow/store/query/export unit tests
blood test apps/blood-rose     # loopback HTTP API + persistence test
```

Note: `blood test` exits `2` when no tests matched; both packages currently
contain tests.

## Build and run

```bash
blood build blood_rose.main -o build/blood-rose
# or
make build
```

Try the bundled captures:

```bash
export ROSE_DB_PATH=/tmp/blood-rose.json
export LOTUS_TRAFFIC_DIR="$PWD/testdata"
export SERVICES="10.10.3.126:8080=starcalc,10.10.3.1:80=web"
./build/blood-rose testdata/starcalc.pcap testdata/tip-toe-flow.pcap testdata/dump-2018-06-27_13.25.31.pcap
./build/blood-rose --list
./build/blood-rose --port 8080 --bind 127.0.0.1
```

Open <http://127.0.0.1:8080/ui>. Without `LOTUS_TRAFFIC_DIR` the `/download`
endpoint answers `403`/`404` for arbitrary paths by design.

## Verification gate

`make verify` runs the full local gate (check, lint, both test suites, build).
Use it before every commit that touches `.blood` files:

```bash
make check
make lint
make test
make verify
```

CI (`.github/workflows/ci.yml`) runs the same commands on Ubuntu with Blood
0.0.28 via the official `setup-blood` action and uploads the built binary.

## Packaging and releases

```bash
make package VERSION=2.0.0
```

requires `dpkg-deb`, `rpmbuild`, `zstd`, `gzip`, `python3` and `tar`. It builds
the binary with `BLOOD_CPU=generic` (pass it in the environment when packaging
on an AVX2 host) and produces in `dist/`:

| Artifact | Platform |
| --- | --- |
| `blood-rose_2.0.0_amd64.deb` | Debian / Ubuntu, depends on `libc6 (>= 2.34)` |
| `blood-rose-2.0.0-1.x86_64.rpm` | Fedora / RHEL, requires `glibc >= 2.34` |
| `blood-rose-2.0.0-1-x86_64.pkg.tar.zst` | Arch Linux (`.PKGINFO` + `.MTREE`) |
| `blood-rose-2.0.0-linux-x86_64.tar.gz` | binary, docs, `packaging/`, `.env.example` |
| `PKGBUILD` | Arch recipe rebuilding from the release tarball |
| `SHA256SUMS` | checksums for all of the above |

Every package installs `/usr/bin/blood-rose`, the `blood-rose.service` systemd
unit (`/usr/lib/systemd/system/`), the `blood-rose(1)` man page and docs in
`/usr/share/doc/blood-rose/`.

Pushing a tag matching `v*.*.*` triggers `.github/workflows/release.yml`:
verifies, builds the binary, runs `make package`, checks the packages, and
creates or updates the GitHub Release with notes and checksums. The workflow
can also be dispatched manually with an existing tag.

## Style

- Blood naming and visibility conventions: exported items are `pub`, helpers are
  `priv`; no bare helpers.
- Functions declare their effects (`needs { … }`, `fails { … }`).
- Prefer `rose_core` helpers over re-implementing parsing logic in the app; add
  core logic to `libs/rose-core` with unit tests.
- Keep the UI self-contained in `ui.blood` (no external assets or build step).
- Escape all dynamic data with `esc()` in `ui.blood`.
