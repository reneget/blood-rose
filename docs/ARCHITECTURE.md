# Architecture

Blood Rose is a single native binary. The pcap analyzer, flow assembler, JSON
store, HTTP API and UI all live in one process; the only shared state is the
JSON store on disk.

```
                 ┌──────────────────────────────────────────────┐
 pcap files ───► │ blood-rose CLI (ingest)                      │
                 │  • rose_core.pcap → net → flow               │
                 │  • TCP reassembly, UDP pseudo-flows          │
                 │  • HTTP extraction, flag regex scan, tags    │
                 └───────────────┬──────────────────────────────┘
                                 │ writes (atomic rename)
                                 ▼
                 ┌──────────────────────────────────────────────┐
                 │ ROSE_DB_PATH (JSON store)                    │
                 │  pcaps · flows · items · tags                │
                 └───────────────▲──────────────────────────────┘
                                 │ loads at startup · saves on /star
                                 ▼
                 ┌──────────────────────────────────────────────┐
                 │ blood-rose server (pkg/http · Rose.App)      │
                 │  /query /flow/{id} /stats /tags /overview …  │
                 │  + embedded UI at /ui (ui.blood, vanilla JS) │
                 └──────────────────────────────────────────────┘
```

## Workspace

```
workspace.blood             pins Blood 0.0.28, members apps/* and libs/*
apps/blood-rose/            package blood_rose (entry blood_rose.main)
  main.blood                CLI: ingest / --list / serve
  server.blood              Rose.App layer, routes, JSON DTOs, loopback test
  ui.blood                  embedded HTML/CSS/JS single-page UI
libs/rose-core/             package rose_core (depends on regex)
  model.blood               FlowItem, Flow, Service, Config, CoreError
  pcap.blood                libpcap reader (LE/BE, us/ns timestamps)
  net.blood                 Ethernet, Linux SLL, raw IP, VLAN, IPv4/IPv6, TCP/UDP
  flow.blood                canonical flow keys, reassembly, HTTP, flag scan
  config.blood              environment-driven configuration
  timefmt.blood             RFC 3339 parse/format in UTC microseconds
  store.blood               JSON store DTOs, load/save, ingest, tag registry
  query.blood               query engine, overview, stats, flags, CIDR
  export.blood              python-requests and pwntools export
```

## Components

### Ingester (`blood-rose <pcap...>`)

Reads classic Libpcap captures from the given paths and appends flows to the
store. Frames are decoded from Ethernet, Linux SLL or raw IP; IPv4 and IPv6 are
supported with TCP and UDP. TCP segments are grouped into canonical
bidirectional flows, ordered by sequence number and deduplicated for
retransmissions. Each flow produces payload items (`c` client→server, `s`
server→client), HTTP request/response views when applicable, and tag/flag
enrichment using `FLAG_REGEX`.

`ROSE_MAX_ITEM_BYTES` caps the stored bytes for one item. The store is rewritten
atomically with `std.sys.Fs.write_atomic` after the run, so a crash never leaves
a half-written JSON document.

### Store (`ROSE_DB_PATH`)

The persisted document is `StoreData`:

| Field | Purpose |
| --- | --- |
| `pcaps` | Ingested capture files (`id`, `name`, path, flow count) |
| `flows` | Assembled flows: endpoints, ports, time span, packet/byte counters, `tags`, `flags`, `flagids`, `id` links, `pcap_id`/`pcap_name` |
| `items` | Decoded payload items per flow (`id`, `flow_id`, `direction`, `kind`, `time`, raw bytes) |
| `tags` | Ordered tag registry: `tcp`, `udp`, `http`, `flag-in`, `flag-out`, `flagid-in`, `flagid-out`, `blocked`, `suricata`, `starred` |

The server loads the store once at startup into `Shared<Mutex<Store>>`; only
`POST /star` writes back to disk. Re-running ingest writes to the same file; a
running server keeps its loaded snapshot until restarted.

### API server (`Rose.App`)

`apps/blood-rose/server.blood` defines `layer Rose.App(move shared, cfg)` on
`pkg/http` and registers every Lotus route. Handlers read query params from the
raw query string, decode JSON request bodies with `std.json.decode`, and return
`http.Response.json` DTOs (or plain-text error blocks for the conversion and
download endpoints, matching Lotus).

### UI (`ui.blood`)

`ui_html()` embeds a self-contained vanilla JS/CSS single-page app at `/ui`:
no build step, no external assets, dark and light themes persisted in
`localStorage`. Tabs cover **Flows**, **Overview**, **Flags** and **Timeline**;
the flow modal shows payload items with hex toggle, star toggle and export
buttons.

## API surface

| Method | Path | Description |
| --- | --- | --- |
| `GET` | `/` | Service descriptor and endpoint list |
| `GET` | `/version` | Name and version |
| `GET` | `/health` | Liveness, version, store reachability |
| `GET` | `/overview` | Counters, top tags, destinations, hourly traffic, services |
| `GET` | `/flags` | Distinct flags and flag ids observed in traffic |
| `POST` | `/query` | Flow search (regex, addresses, ports, time, tags, flags, flag ids, service) |
| `GET` | `/flow/{id}` | Full flow detail with payload items |
| `GET` | `/stats` | Per-tick tag/flag counters (`service`, `tick_from`, `tick_to`) |
| `GET` | `/tags` | Tag registry |
| `GET` | `/services` | Configured service map |
| `GET` | `/tick_info` | Round start, tick length, flag lifetime |
| `GET` | `/flag_regex` | Configured flag regex |
| `GET` | `/under_attack` | Stub returning `{}` |
| `POST` | `/star` | Toggle the `starred` tag on a flow and persist |
| `POST` | `/to_single_python_request` | `requests` snippet for one item |
| `GET` | `/to_python_request/{id}` | `requests` snippet for a flow |
| `GET` | `/to_pwn/{id}` | `pwntools` script for a flow |
| `GET` | `/download?file=…` | Download a file under a configured traffic directory (traversal-guarded) |
| `GET` | `/ui` | Embedded single-page UI |

### Query body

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

Regex matching is case-insensitive. IPv4 address filters accept a single
address or CIDR; IPv6 uses case-insensitive string equality.

## Operational notes

- `ROSE_DB_PATH` is the only stateful file; back it up or copy it between
  instances.
- Ingest and serve are separate invocations on the same store file. Ingest
  before serving, or restart the server after ingesting more captures.
- `GET /health` always returns `200` when the process is up; the JSON reports
  `"database": "reachable"` for the loaded store.
- `/download` normalises the requested path lexically and only serves files
  under `LOTUS_TRAFFIC_DIR` or `DUMP_PCAPS`.
- The server binds `127.0.0.1` by default; pass `--bind 0.0.0.0` to expose it on
  the network. Do not expose Blood Rose to the public internet.
