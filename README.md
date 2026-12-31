# Blood Rose

**Blood Rose** is a fork of [Lotus](https://github.com/reneget/lotus) — a self-hosted
Attack/Defence CTF traffic analyzer — reimplemented from scratch in the
[Blood](https://bloodlang.org) programming language (toolchain `0.0.28`).

It keeps the Lotus HTTP API surface and works with the same traffic captures
(PCAP fixtures from `testdata/`), but ships as a single native binary with an
embedded UI and a JSON-file store instead of Go/Python services, PostgreSQL and
a Node frontend.

## What it does

- Reads classic Libpcap captures (Ethernet, Linux SLL, raw IP; IPv4/IPv6; TCP/UDP).
- Reassembles bidirectional TCP flows (sequence-ordered, retransmit-aware) and UDP
  pseudo-flows, extracts HTTP payloads, scans for flags with a regex and extracts
  flag IDs.
- Tags flows: `tcp`, `udp`, `http`, `flag-in`, `flag-out`, `flagid-in`,
  `flagid-out`, `blocked`, `suricata`, `starred`.
- Serves the Lotus-compatible JSON API plus an embedded dark/light UI (gold
  `#beb775` palette) with flow search, overview, flag inventory and a tick timeline.
- Exports captured requests as `python-requests` or `pwntools` scripts.

## Build & run

Requirements: the `blood` toolchain (`0.0.28`) in `PATH`. Run all commands from
the workspace root (this directory).

```bash
blood check libs/rose-core
blood check apps/blood-rose
blood lint libs/rose-core
blood lint apps/blood-rose
blood build blood_rose.main -o build/blood-rose
```

Or via `make`: `make build`, `make check`, `make lint`, `make test`, `make verify`.

### CLI

```bash
# Serve the API and UI (default http://127.0.0.1:8080)
ROSE_DB_PATH=blood-rose.json ./build/blood-rose --port 8080 --bind 127.0.0.1

# Ingest one or more captures into the store, then exit
ROSE_DB_PATH=blood-rose.json ./build/blood-rose testdata/starcalc.pcap testdata/tip-toe-flow.pcap

# Show what is stored
./build/blood-rose --list
```

Open <http://127.0.0.1:8080/ui> for the UI.

## Configuration (environment)

| Variable | Default | Meaning |
|---|---|---|
| `ROSE_DB_PATH` | `blood-rose.json` | Path of the persistent JSON store |
| `LOTUS_TRAFFIC_DIR` | `/traffic` | Directory allowed by `/download` |
| `DUMP_PCAPS` | value of `LOTUS_TRAFFIC_DIR` | Second directory allowed by `/download` |
| `FLAG_REGEX` | `[A-Z0-9]{31}=` | Flag extraction regex |
| `TICK_LENGTH` | `120000` | Tick length in milliseconds |
| `FLAG_LIFETIME` | `5` | Flag lifetime in ticks |
| `TICK_START` | `2018-06-27T13:00:00+02:00` | RFC 3339 start of tick 0 |
| `SERVICES` | empty | `ip:port=name,ip:port=name` service map |
| `VM_IP` | empty | Catch-all `"other"` service (port wildcard `-1` in `/services`) |
| `ROSE_MAX_ITEM_BYTES` | `4194304` | Maximum stored payload bytes per item |

## HTTP API

| Method | Path | Description |
|---|---|---|
| GET | `/` | API index |
| GET | `/health` | `{"status":"ok","version":"2.0.0","database":"reachable"}` |
| GET | `/version` | Name and version |
| GET | `/overview` | Aggregate counts, top tags, destinations, traffic per hour |
| GET | `/flags` | Captured flags and flag IDs |
| POST | `/query` | Flow search (regex, CIDR, ports, time, tags, flags, service) |
| GET | `/flow/{id}` | Flow detail including payload items |
| GET | `/stats` | Per-tick statistics (`service`, `tick_from`, `tick_to`) |
| GET | `/tags` | Registered tags |
| GET | `/services` | Configured services |
| GET | `/tick_info` | Tick configuration |
| GET | `/flag_regex` | Configured flag regex |
| GET | `/under_attack` | Stub `{}` |
| POST | `/star` | Toggle the `starred` tag on a flow and persist |
| POST | `/to_single_python_request` | Convert one item (`id`, `index`, `tokenize`, `use_requests_session`) |
| GET | `/to_python_request/{id}` | Convert all requests in a flow to `requests` code |
| GET | `/to_pwn/{id}` | Convert a flow to a pwntools script |
| GET | `/download?file=…` | Download a file under `LOTUS_TRAFFIC_DIR` or `DUMP_PCAPS` |
| GET | `/ui` | Embedded single-page UI |

Error responses mirror Lotus: JSON `{"error": "..."}` with status 400/404 for
`/query`, `/flow/{id}`, `/star`; plain-text `There was an error while converting...`
and `There was an error while downloading...` blocks for the conversion/download
endpoints.

## Project layout

```
workspace.blood
apps/blood-rose/        CLI, HTTP layer, API handlers, embedded UI
  main.blood            argument parsing, ingest/list/serve
  server.blood          Rose.App (http.App), routes, JSON DTOs, tests
  ui.blood              embedded HTML/CSS/JS
libs/rose-core/         core library (package rose_core)
  model.blood           core types and config model
  pcap.blood            libpcap reader
  net.blood             Ethernet/SLL/IP/TCP/UDP decoding
  flow.blood            flow reassembly, HTTP and flag enrichment
  config.blood          environment configuration
  timefmt.blood         RFC 3339 formatting/parsing
  store.blood           JSON store, DTOs, ingest, tags
  query.blood           flow query, detail, overview, stats, flags
  export.blood          python-requests / pwntools export
testdata/               sample PCAPs and fixtures
```

See `docs/PORTING.md` for what changed relative to Lotus.

## License

GPL-3.0-or-later, same as Lotus and its upstream ancestors. See `LICENSE` and
`NOTICE`.
