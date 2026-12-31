# Configuration

Blood Rose is configured through environment variables. Copy `.env.example` to
`.env` as a starting point and export the values before starting the binary, or
set them in your service manager.

```bash
set -a; . ./.env; set +a
./build/blood-rose --port 8080
```

## Core

| Variable | Default | Description |
| --- | --- | --- |
| `ROSE_DB_PATH` | `blood-rose.json` | Persistent JSON store path |
| `LOTUS_TRAFFIC_DIR` | `/traffic` | Directory allowed for `GET /download?file=…` |
| `DUMP_PCAPS` | `LOTUS_TRAFFIC_DIR` | Second directory allowed for `/download` |
| `ROSE_MAX_ITEM_BYTES` | `4194304` | Maximum stored payload bytes per item |

### `SERVICES`

Destinations are labelled using this map:

```dotenv
SERVICES="10.10.3.1:5000=starcalc,10.10.3.1:8080=shop,10.10.3.1:9090=api"
```

The parser is intentionally forgiving: malformed entries are skipped. `VM_IP`
adds a catch-all `other` service for unmatched destinations; in `/services` its
port is the wildcard `-1`.

## Game timing

| Variable | Default | Description |
| --- | --- | --- |
| `TICK_START` | `2018-06-27T13:00:00+02:00` | Tick 0 start (RFC 3339) |
| `TICK_LENGTH` | `120000` | Tick length in milliseconds |
| `FLAG_LIFETIME` | `5` | Flag lifetime in ticks |
| `FLAG_REGEX` | `[A-Z0-9]{31}=` | Regex used to recognise flags |
| `VM_IP` | *(empty)* | Game-network VM IP for the catch-all service |

The UI derives ticks from `TICK_START`, `TICK_LENGTH` and `FLAG_LIFETIME`
through `GET /tick_info`.

## Traffic ingest

Blood Rose reads captures from the command line:

```bash
./build/blood-rose testdata/starcalc.pcap testdata/tip-toe-flow.pcap
```

Every file is decoded, assembled and appended to the store; the store is saved
atomically at the end of the run. Use `./build/blood-rose --list` to inspect the
stored flows, or start the server (`./build/blood-rose --port 8080`) to browse
them.

Typical loop:

```bash
tcpdump -i eth0 -G 180 -w "traffic_%H:%M:%S.pcap" port 8080
rsync -avz root@vulnbox:/pcaps ./pcaps
./build/blood-rose ./pcaps/*.pcap
./build/blood-rose --port 8080 --bind 0.0.0.0
```

The server loads the store at startup. Re-run ingest and restart the server to
pick up new captures.

## Server flags

| Flag | Default | Description |
| --- | --- | --- |
| `--port`, `-p` | `8080` | HTTP listen port |
| `--bind` | `127.0.0.1` | Bind address (`0.0.0.0` / `*` / `any` for all interfaces) |
| `--list` | | Print stored flows and exit |
| `--version`, `-V` | | Print version and exit |
| `--help`, `-h` | | Print help |

## Suricata

The `suricata` / `blocked` / `enemy` tag names are reserved in the tag
registry, but the Suricata EVE enrichment pipeline is not wired yet. See
[PORTING.md](./PORTING.md) for the current gaps relative to Lotus.
