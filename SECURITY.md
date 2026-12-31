# Security Policy

## Supported versions

Only the latest commit on `main` and the latest published release are supported.

## Reporting a vulnerability

Blood Rose is an Attack/Defence tool and is normally run on private networks,
so it has no long-lived public instances. Report problems through GitHub:

1. **Preferred:** private vulnerability reporting — open the **Security** tab,
   choose **Advisories**, then **Report a vulnerability**. The report stays
   visible only to the maintainers.
2. A regular GitHub issue is fine for anything that is not sensitive.

There is no email contact. Please do not open a public issue for a report that
could be exploited against a running instance.

## Deployment notes

- Blood Rose stores captured traffic, flags and credentials in `ROSE_DB_PATH`
  and serves them without authentication. Do not expose it to the public
  internet; run it on an internal network or behind a VPN and put
  authentication in front if more than your team can reach it.
- The default bind address is `127.0.0.1`. Only use `--bind 0.0.0.0` on trusted
  networks.
- `GET /download` is restricted to files under `LOTUS_TRAFFIC_DIR` and
  `DUMP_PCAPS`; keep those directories tight.
