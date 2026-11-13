# kive_server

Single-node **kive server** (HTTPS API + ops UI). One allocation, TLS on the host port, bearer token from KV — not stored in `kive.server.conf`.

**Version:** 1.0.0

Image: `localhost/kive-server:1.0.0`, built by `make start` from `ghcr.io/kive-sh/kive:latest` (runs as uid/gid 1000).
The deploy tag tracks kit `version()`; the base image tracks the published engine on ghcr.
`latest` is not the deploy tag. The pod uses `imagePullPolicy: Never`, so a missing local image fails play instead of pulling.

```bash
podman build --network=host -t localhost/kive-server:1.0.0 -f kive_server/Containerfile kive_server
```

## Use as a template

`kive_server/` is the job. Copy it to `workspace/jobs/kive_server/`.

```bash
kive job create kive_server --job-template=kive_server
```

Sources use `[[job_name]]` / `.bt` so ports, selectors, and container names follow the job folder name.

Label **one** worker with the job folder name:

```text
worker {
  host("10.0.0.1");
  labels("kive_server");
  memory("4 gb");
  cpu("4 ghz");
}
```

A second worker with the same label fails `kive build`. `role("controller")` allows exactly one allocation.

## Role

Standalone control plane. The container owns `--root` at `/var/lib/kive` (host `./data`). It does not mount worker SSH keys or deploy other jobs from inside the pod in this kit.

Use it as the subject of `make test-kits KITS=kive_server` from kive-go (`workers(1)`).

## Optimizations

When changing an optimization, update **this section** in the same change.

| Area | What | Source / formula |
|------|------|------------------|
| **Memory budget** | Cgroup from RAM available to the server `$M` | `[kive_server] memory` in `bucket.jobs.conf` → KV `memory` (MB) |
| **CPU budget** | CPU request millicores from kive reservation | `[kive_server] cpu` → KV `cpu` (MHz) → `clamp(2, 262144, mhz)`. No CFS quota |
| **memory limit** | Hard cgroup ceil | `$M` |
| **memory request** | Soft reserve | `min_memory_mb` |
| **ulimits** | Avoid FD / process exhaustion | nofile/nproc 65536 |
| **restart / grace** | Survive host restarts | Quadlet `Restart=always`, `init: true`, 60s grace; `TimeoutStopSec=40` |
| **Single node** | Reject a second allocation on deploy | `min_allocations_count { role("controller", [1]) }` |
| **TLS** | Required off loopback | Generated `certs/server`; listen `0.0.0.0` on `[[job_name]]_port_https` |
| **Token** | Bearer for API/UI | `secrets.serve_token`; env `KIVE_SERVE_TOKEN` at start, never in conf |
| **THP** | Avoid latency spikes | Quadlet `ExecStartPre` sets `never` |
| **Image** | Published engine + kit entrypoint | `Containerfile` `FROM ghcr.io/kive-sh/kive:latest` → tag `localhost/kive-server:1.0.0` |

**Recommended reservation**

```text
job kive_server {
  memory("512 mb");
  cpu("1200 mhz");
  role("controller");
}
```

`memory` must sit within manifesto bounds (`512 mb`–`4096 mb`). `cpu` must sit within `600 mhz`–`4800 mhz`.

## Placement

| Setting | Value |
|---------|-------|
| Selector | `[[job_name]]` |
| Memory | min `512 mb`, max `4096 mb` |
| CPU | min `600 mhz`, max `4800 mhz` |
| Port | `[[job_name]]_port_https` (`https`) |
| `min_allocations_count` | `role("controller", [1])` |

## Container / Quadlet

| Setting | Value |
|---------|-------|
| network | `hostNetwork` |
| data | `./data` → `/var/lib/kive` (server root, bucket dirs created here) |
| tls | `./certs` → `/etc/kive/tls` |
| conf | `./kive.server.conf` → `/var/lib/kive/kive.server.conf` |
| token | `/run/kive-<bucket>-<job>/serve_token` → `/etc/kive/serve_token` |

Readiness probes `GET https://<worker>:<port>/` (login shell, status 200). Health checks trust the bucket CA.

## Token and connect

```bash
kive cat kv get --reveal secrets/job/kive_server serve_token
```

Open `https://<worker-ip>:<port>/` and paste the token into the UI login. API clients send `Authorization: Bearer …`.

## Deploy

```bash
kive build
kive deploy --jobs kive_server
kive health_check --jobs kive_server --wait
```

From kive-go (when asset workers are configured):

```bash
make test-kits KITS=kive_server
```

## Troubleshooting

| Symptom | Likely cause |
|---------|----------------|
| Readiness never passes | Image not built (`localhost/kive-server:1.0.0`), empty `serve_token`, or TLS files missing under `./certs` |
| `403` / auth errors | Wrong bearer token; rotate via redeploy after clearing flags only when intended |
| Second allocation on deploy | Two workers labeled `kive_server`; keep one label |
| `manifest unknown` on build | No ghcr tag for the pinned version yet — kit uses `ghcr.io/kive-sh/kive:latest`; rebuild after `kive deploy` |
| Pull errors at play | `imagePullPolicy: Never` — run `make start` on the worker so the image exists locally |

No Compose `dev/` stack. No Prometheus scrape (observe profile allows that omission).
