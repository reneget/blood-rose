# Blood Rose

<p align="center">
  <img src="./assets/banner.svg" alt="Blood Rose — attack/defence flow analyzer" width="100%" />
</p>

<p align="center">
  <a href="./README.ru.md">Русская версия</a> ·
  <a href="./docs/ARCHITECTURE.md">Architecture</a> ·
  <a href="./docs/CONFIGURATION.md">Configuration</a> ·
  <a href="./docs/DEVELOPMENT.md">Development</a> ·
  <a href="./docs/PORTING.md">Porting from Lotus</a> ·
  <a href="#security">Security</a>
</p>

<p align="center">
  <a href="https://github.com/reneget/blood-rose/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/reneget/blood-rose/actions/workflows/ci.yml/badge.svg" /></a>
  <a href="https://github.com/reneget/blood-rose/releases"><img alt="Release" src="https://img.shields.io/github/v/release/reneget/blood-rose?color=795c11" /></a>
  <img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-beb775" />
  <img alt="Language: Blood 0.0.28" src="https://img.shields.io/badge/language-Blood%200.0.28-e06c6c" />
  <img alt="Build: single binary" src="https://img.shields.io/badge/build-single%20binary-8eac50" />
  <img alt="API: HTTP · JSON" src="https://img.shields.io/badge/api-HTTP%20%C2%B7%20JSON-bccccb" />
</p>

**Blood Rose** is a self-hosted traffic analyzer built for Attack/Defence CTF
competitions — a fork of [Lotus](https://github.com/reneget/lotus) rewritten
from scratch in the [Blood](https://bloodlang.org) programming language
(toolchain `0.0.28`). It turns the packets your services see into a searchable
timeline of flows and decoded payloads, finds flags where they belong, and
turns captured requests into replayable scripts.

It keeps the Lotus HTTP API surface and works with the same captures, but ships
as a **single native binary** with an embedded UI and a JSON-file store instead
of Go/Python services, PostgreSQL/TimescaleDB and a Node frontend.

It descends from [Lotus](https://github.com/reneget/lotus),
[Tulip](https://github.com/OpenAttackDefenseTools/tulip) and
[flower](https://github.com/secgroup/flower); attribution is preserved in
[NOTICE](./NOTICE).

---

## Why Blood Rose

During an Attack/Defence round you do not need another dashboard — you need to
answer one question fast: *what just hit my service?* Blood Rose is built
around that loop and around keeping the deployment trivial.

- **One binary, no stack.** The pcap reader, assembler, flag scanner, HTTP API
  and UI are compiled into a single Blood executable. No Docker Compose, no
  database to run, no Node build.
- **Search the decoded payload, not the pcap.** Case-insensitive regex across
  reassembled HTTP requests and responses, filtered by tags, services, ports,
  flags and time.
- **Follow a flow end to end.** Every flow keeps its client/server payload
  items; open one to inspect the decoded exchange, switch to hex, star it, or
  copy a replay script.
- **Turn traffic into an exploit.** One click produces a ready-to-run
  `pwntools` script or a `requests` snippet for the exact flow or item.
- **See the shape of the round.** Overview counters, top tags and destinations,
  flag inventory and a per-tick timeline show what was hit and when.
- **A store you can copy.** All flows, items, tags and flags live in one JSON
  document written atomically, so backup is a file copy.

## Features

| Area | What you get |
| --- | --- |
| **Traffic** | Classic libpcap reader (Ethernet, Linux SLL, raw IP; LE/BE, µs/ns), IPv4/IPv6, TCP/UDP, VLAN; sequence-ordered TCP reassembly and UDP pseudo-flows |
| **Analysis** | HTTP request/response extraction, raw client/server payload items, flow summary, hex view |
| **Search** | Case-insensitive regex, IPv4 CIDR/address, destination port, time range, service, tag include/exclude with AND/OR modes, flag and flag-id filters, result limit |
| **Flags** | Configurable `FLAG_REGEX` scan on payloads, `flag-in` / `flag-out` / `flagid-in` / `flagid-out` tags, `/flags` inventory, persisted starring |
| **Export** | `pwntools` scripts and `requests` snippets generated from a flow or a single item, with optional `Session` |
| **Correlation** | Per-tick stats endpoint, flows-per-tick timeline, top tags, destinations and hourly traffic in `/overview` |
| **API** | Lotus-compatible routes: `/query`, `/flow/{id}`, `/stats`, `/tags`, `/services`, `/tick_info`, `/overview`, `/flags`, `/star`, `/to_python_request`, `/to_pwn`, `/download`, `/health` |
| **Operations** | Single native binary, environment-driven config, atomic JSON store, traversal-guarded downloads, CI and release workflows |
| **Experience** | Embedded vanilla JS UI at `/ui` — dark/light themes, filter panel, flow modal, overview, flags and timeline tabs, no external assets |

### Interface

Blood Rose ships a self-contained interface built around Lotus' ideas: **one
accent** (a muted petrichor gold, with a blood-red highlight for flags),
**generous silence** (hairlines, micro-labels, quiet panels) and **keyboard and
URL-light operation** (everything is a route on the same binary).

<p align="center">
  <img src="./assets/banner.svg" alt="Blood Rose palette and identity" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-home.png" alt="Blood Rose home — flow list, filter panel and tags" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-flow.png" alt="Blood Rose flow view — decoded HTTP request/response, tags, flags and export actions" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-overview.png" alt="Blood Rose overview — counters, top tags, destinations, hourly traffic and services" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-flags.png" alt="Blood Rose flags — captured flags and flag ids" width="100%" />
</p>

Palette: `#e06c6c` · `#beb775` · `#795c11` · `#8eac50` · `#bccccb` · `#4a662f`.

## Quick start

### Release packages

Every release publishes native packages for Debian/Ubuntu, Fedora and Arch
Linux plus a generic Linux x86-64 tarball under
[Releases](https://github.com/reneget/blood-rose/releases). The current
release is `v2.0.0`:

| Release artifact | Platform | Install |
| --- | --- | --- |
| `blood-rose_2.0.0_amd64.deb` | Debian / Ubuntu (glibc 2.34+) | `sudo apt install ./blood-rose_2.0.0_amd64.deb` |
| `blood-rose-2.0.0-1.x86_64.rpm` | Fedora / RHEL | `sudo dnf install ./blood-rose-2.0.0-1.x86_64.rpm` |
| `blood-rose-2.0.0-1-x86_64.pkg.tar.zst` | Arch Linux | `sudo pacman -U ./blood-rose-2.0.0-1-x86_64.pkg.tar.zst` |
| `blood-rose-2.0.0-linux-x86_64.tar.gz` | any Linux x86-64 | binary, docs, `packaging/` |
| `PKGBUILD` | Arch Linux | `makepkg -si` (builds from the tarball) |
| `SHA256SUMS` | | checksums for every artifact |

```bash
base=https://github.com/reneget/blood-rose/releases/download/v2.0.0

# Debian / Ubuntu
curl -fsSLO "$base/blood-rose_2.0.0_amd64.deb"
sudo apt install ./blood-rose_2.0.0_amd64.deb

# Fedora / RHEL
curl -fsSLO "$base/blood-rose-2.0.0-1.x86_64.rpm"
sudo dnf install ./blood-rose-2.0.0-1.x86_64.rpm

# Arch Linux
curl -fsSLO "$base/blood-rose-2.0.0-1-x86_64.pkg.tar.zst"
sudo pacman -U ./blood-rose-2.0.0-1-x86_64.pkg.tar.zst
```

The packages install `/usr/bin/blood-rose`, the `blood-rose.service` systemd
unit, a man page and docs in `/usr/share/doc/blood-rose/`. The binary is built
with `BLOOD_CPU=generic` and requires only glibc 2.34 or newer.

Manual install from the tarball:

```bash
curl -fsSLO "$base/blood-rose-2.0.0-linux-x86_64.tar.gz"
curl -fsSLO "$base/SHA256SUMS"
sha256sum --ignore-missing -c SHA256SUMS
tar xzf blood-rose-2.0.0-linux-x86_64.tar.gz
cd blood-rose-2.0.0
./blood-rose --version
```

### From source

Requirements: the **Blood `0.0.28`** toolchain in `PATH` (pinned in
`workspace.blood`), Clang 16+ and glibc 2.34+ for the produced binary.

```bash
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

git clone https://github.com/reneget/blood-rose.git
cd blood-rose
make verify          # check + lint + tests + build
```

Or step by step from the workspace root:

```bash
blood check libs/rose-core
blood check apps/blood-rose
blood lint libs/rose-core
blood lint apps/blood-rose
blood test libs/rose-core
blood test apps/blood-rose
blood build blood_rose.main -o build/blood-rose
```

### Run it

Ingest the bundled captures into a store, then serve the API and UI:

```bash
export ROSE_DB_PATH="$PWD/blood-rose.json"
export LOTUS_TRAFFIC_DIR="$PWD/testdata"
export SERVICES="10.10.3.126:8080=starcalc,10.10.3.1:80=web"
export VM_IP="10.10.3.1"
export FLAG_REGEX="[A-Z0-9]{31}="

./build/blood-rose testdata/starcalc.pcap testdata/tip-toe-flow.pcap testdata/dump-2018-06-27_13.25.31.pcap
./build/blood-rose --list          # inspect what is stored
./build/blood-rose --port 8080 --bind 127.0.0.1
```

Open <http://127.0.0.1:8080/ui> for the interface. The CLI has four modes:

| Command | Action |
| --- | --- |
| `blood-rose <pcap...>` | ingest the captures into `ROSE_DB_PATH` and exit |
| `blood-rose --list` | print stored flows and exit |
| `blood-rose [--port P] [--bind ADDR]` | serve the API and embedded UI (default `127.0.0.1:8080`) |
| `blood-rose --help` / `--version` | usage / version (`2.0.0`) |

The packages also ship a `blood-rose.service` systemd unit that keeps its store
in `/var/lib/blood-rose/`:

```bash
sudo install -d /etc/blood-rose
sudo cp /usr/share/doc/blood-rose/.env.example /etc/blood-rose/blood-rose.env
sudo systemctl enable --now blood-rose
```

## Configuration

Everything is environment driven. Copy [`.env.example`](./.env.example) as a
starting point; the full reference lives in
[docs/CONFIGURATION.md](./docs/CONFIGURATION.md).

| Variable | Default | Meaning |
| --- | --- | --- |
| `ROSE_DB_PATH` | `blood-rose.json` | Persistent JSON store path |
| `LOTUS_TRAFFIC_DIR` | `/traffic` | Directory allowed for `/download` |
| `DUMP_PCAPS` | `LOTUS_TRAFFIC_DIR` | Second directory allowed for `/download` |
| `SERVICES` | *(empty)* | `ip:port=name,…` map used to label destinations |
| `VM_IP` | *(empty)* | Catch-all `other` service (wildcard port `-1` in `/services`) |
| `TICK_START` | `2018-06-27T13:00:00+02:00` | Tick 0 start (RFC 3339) |
| `TICK_LENGTH` | `120000` | Tick length in milliseconds |
| `FLAG_LIFETIME` | `5` | Flag lifetime in ticks |
| `FLAG_REGEX` | `[A-Z0-9]{31}=` | Regex used to recognise flags |
| `ROSE_MAX_ITEM_BYTES` | `4194304` | Maximum stored payload bytes per item |

Example service map:

```dotenv
SERVICES="10.10.3.1:5000=starcalc,10.10.3.1:8080=shop,10.10.3.1:9090=api"
VM_IP="10.10.3.1"
```

## HTTP API

The server exposes the Lotus routes with matching paths, methods and response
shapes (details in [docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md)):

| Method | Path | Description |
| --- | --- | --- |
| `GET` | `/` | API index and endpoint list |
| `GET` | `/health` | Liveness, version, store reachability |
| `GET` | `/version` | Name and version |
| `GET` | `/overview` | Counters, top tags, destinations, hourly traffic, services |
| `GET` | `/flags` | Distinct flags and flag ids observed in traffic |
| `POST` | `/query` | Flow search (regex, addresses, ports, time, tags, flags, flag ids, service) |
| `GET` | `/flow/{id}` | Flow detail with payload items |
| `GET` | `/stats` | Per-tick tag/flag counters (`service`, `tick_from`, `tick_to`) |
| `GET` | `/tags` | Tag registry |
| `GET` | `/services` | Configured service map |
| `GET` | `/tick_info` | Round start, tick length, flag lifetime |
| `GET` | `/flag_regex` | Configured flag regex |
| `GET` | `/under_attack` | Stub `{}` (visualizer proxy reserved) |
| `POST` | `/star` | Toggle the `starred` tag on a flow and persist |
| `POST` | `/to_single_python_request` | `requests` snippet for one item (`id`, `index`, `tokenize`, `use_requests_session`) |
| `GET` | `/to_python_request/{id}` | `requests` snippet for a flow |
| `GET` | `/to_pwn/{id}` | `pwntools` script for a flow |
| `GET` | `/download?file=…` | Download a capture (traversal-guarded) |
| `GET` | `/ui` | Embedded single-page UI |

Query body:

```json
{
  "regex_insensitive": "GET /admin",
  "ip_dst": "10.10.3.1",
  "port_dst": 8080,
  "time_from": "2024-11-30T13:00:00Z",
  "time_to": "2024-11-30T13:05:00Z",
  "tags_include": ["http"],
  "tags_exclude": ["blocked"],
  "tag_intersection_mode": "AND",
  "flags": ["FLAG{…}"],
  "flagids": ["abc123"],
  "service": "shop",
  "limit": 100
}
```

## Project layout

```
workspace.blood               # workspace root, pins Blood 0.0.28
package.lock                  # locked Blood package dependencies
Makefile                      # build / check / lint / test / package
packaging/                    # systemd unit, man page, Arch PKGBUILD template
scripts/package.sh            # builds tarball, .deb, .rpm, Arch package, sums
apps/blood-rose/              # CLI, HTTP server, embedded UI (package blood_rose)
  main.blood                  # argument parsing, ingest / list / serve
  server.blood                # Rose.App (http.App), routes, JSON DTOs, loopback test
  ui.blood                    # embedded HTML/CSS/JS single-page UI
libs/rose-core/               # analyzer core (package rose_core)
  model.blood                 # flow, item, service, config types
  pcap.blood                  # libpcap reader
  net.blood                   # Ethernet/SLL/VLAN/IP/TCP/UDP decoding
  flow.blood                  # reassembly, HTTP extraction, flag enrichment
  config.blood                # environment configuration
  timefmt.blood               # RFC 3339 formatting/parsing
  store.blood                 # JSON store DTOs, load/save, ingest, tags
  query.blood                 # flow query, detail, overview, stats, flags
  export.blood                # python-requests / pwntools export
testdata/                     # sample captures and fixtures
assets/                       # banner and UI screenshots
docs/                         # architecture, configuration, development, porting
.github/workflows/            # CI and Release pipelines
```

### Continuous integration and releases

- **CI** ([`.github/workflows/ci.yml`](./.github/workflows/ci.yml)) runs `blood check`,
  `blood lint` and `blood test` for both packages, builds `blood-rose` and
  uploads it as a workflow artifact.
- **Release** ([`.github/workflows/release.yml`](./.github/workflows/release.yml))
  runs on `v*.*.*` tags: verifies, builds the binary with `BLOOD_CPU=generic`,
  packages the Linux tarball plus Debian `.deb`, Fedora `.rpm` and Arch
  `.pkg.tar.zst` packages, and publishes the GitHub Release with `PKGBUILD`
  and `SHA256SUMS`.

See [docs/DEVELOPMENT.md](./docs/DEVELOPMENT.md) for the local workflow and
[docs/PORTING.md](./docs/PORTING.md) for the differences from Lotus.

<a id="security"></a>
## Security

A Blood Rose instance usually holds sensitive material — captured flags,
credentials, session cookies. It serves its API and store without
authentication. **Do not expose it to the public internet.** Run it on an
internal network or behind a VPN, keep the bind address on loopback unless you
need LAN access, and put authentication in front if more than your team can
reach it. See [SECURITY.md](./SECURITY.md).

## Credits and license

Blood Rose is a fork of [Lotus](https://github.com/reneget/lotus) by reneget,
which is a fork of [Tulip](https://github.com/OpenAttackDefenseTools/tulip) by
Team Europe, which in turn builds on
[flower](https://github.com/secgroup/flower). Original authors and contributors
are credited in [NOTICE](./NOTICE). Licensed under the GNU General Public
License v3.0 — see [LICENSE](./LICENSE).

If you build on Blood Rose, keep the attribution chain intact.
