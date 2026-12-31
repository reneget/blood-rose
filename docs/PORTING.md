# Porting Lotus to Blood

Blood Rose is a from-scratch Blood implementation of Lotus' analyzer. The
original Lotus lives on the `lotus-upstream` branch (a branch, not a remote) so
its history stays available while `main` carries the rewrite.

## What changed

| Area | Lotus | Blood Rose |
|---|---|---|
| Language / build | Go + Python services, React/Vite frontend | Blood 0.0.28, single binary `blood-rose` |
| Storage | PostgreSQL / TimescaleDB + bsqlite | In-memory `rose_core.Store`, atomic JSON file (`ROSE_DB_PATH`) |
| Capture input | Suricata upload / go-importer | `blood-rose <pcap...>` ingest CLI; core pcap reader in `rose-core` |
| API server | FastAPI (`services/api/webservice.py`) | `pkg/http` `http.App` layer `Rose.App` |
| UI | React 18 + Vite, served by nginx | Embedded vanilla JS/CSS/HTML in `apps/blood-rose/ui.blood` at `/ui` |
| Suricata integration | signatures, blocked/suricata/enemy tags | tag vocabulary kept; signatures are always empty (`{}` to `/under_attack`) |
| Download | FastAPI FileResponse with path check | `/download?file=…` with lexical normalisation under `LOTUS_TRAFFIC_DIR` / `DUMP_PCAPS` |
| Config | env vars (`.env`) | same names where applicable, plus `ROSE_DB_PATH` and `ROSE_MAX_ITEM_BYTES` |

## API compatibility

The following Lotus routes are implemented with matching paths, methods and
response shapes:

- `/`, `/health`, `/version`, `/tick_info`, `/overview`, `/flags`
- `POST /query` (`FlowQueryReq` fields, regex `(?i)`, IPv4 CIDR, time bounds,
  tag include/exclude with `tag_intersection_mode` `OR`/`AND`, flags, flagids,
  `service`, `limit`; newest-first `rank`)
- `GET /flow/{id}` (404 `Invalid flow id` / `Flow not found`; items with base64
  `data`, RFC 3339 `time`)
- `GET /stats` (`service`, `tick_from`, `tick_to`; 1-based tick numbering from
  `TICK_START`)
- `GET /tags`, `/services` (wildcard service port is `-1`), `/flag_regex`,
  `/under_attack`
- `POST /star` (`{"id": …, "star": true|false}`, text `ok!`, persisted to the
  JSON store; errors `Missing 'id'` / `Invalid 'id'`)
- `POST /to_single_python_request?id=…&index=…&tokenize=…&use_requests_session=…`
- `GET /to_python_request/{id}`, `GET /to_pwn/{id}`
- `GET /download?file=…`

## Known differences / roadmap

- Suricata EVE ingestion and the `blocked` / `suricata` / `enemy` signature
  pipeline are not wired yet; the tag names and fields are reserved.
- Flags are extracted by the configured `FLAG_REGEX` on payload bytes; flag-id
  extraction is a placeholder that can be extended in `rose_core.flow`.
- The store is a single JSON document loaded at startup and atomically rewritten
  on `/star` and ingest; concurrent ingest while serving requires restart to
  reload.

## Core module map

- `model.blood` — `CoreError`, `FlowItem`, `Packet`, TCP flags, `Flow`, `Service`, `Config`.
- `pcap.blood` — Libpcap global/record parsing (LE/BE, micro/nano timestamps), link types.
- `net.blood` — Ethernet, Linux SLL, raw IP, VLAN, IPv4/IPv6, TCP/UDP decode.
- `flow.blood` — canonical flow keys, reassembly, HTTP request/response parsing,
  flag scan, `make_id` deterministic UUIDs.
- `store.blood` — `ItemRec`/`FlowRec`/`PcapRec`/`StoreData` JSON DTOs, save/load,
  ingest, tag registry, API view conversion.
- `query.blood` — query engine, overview, stats, flag inventory, IPv4 CIDR.
- `export.blood` — Python `requests` and pwntools script generation.
- `timefmt.blood` — RFC 3339 parsing and formatting in UTC microseconds.
