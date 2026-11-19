# kive_server

Single-node **kive server** (HTTPS API + ops UI). One allocation, TLS on the host port, bearer token from KV — not stored in `kive.server.conf`.

**Version:** 1.0.0

Image: `<image_registry>/kive-server:1.0.0` (runs as uid/gid 1000). `latest` is a convenience alias and is not the deploy tag. When `image_registry` is unset, kube.yml uses `ghcr.io/kive-sh`.

```bash
podman pull ghcr.io/kive-sh/kive-server:1.0.0
```

## Build and publish the image

`_build/` is the image factory. The runtime image layers the kit entrypoint on `KIVE_SOURCE_IMAGE` (`ghcr.io/kive-sh/kive:latest`).

```bash
cd kive_server/_build
make build IMAGE_REGISTRY=localhost
```

Publish after the immutable tag exists:

```bash
cd kive_server/_build
make push \
  IMAGE_REGISTRY=ghcr.io/kive-sh \
  PLATFORMS=linux/amd64,linux/arm64
```

Set `image_registry` in `workspace/bucket.conf` to that namespace. Change the tag in `kube.yml.tpl.bt` only after the new image is pushed.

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
| **Image** | Published engine + kit entrypoint | `ghcr.io/kive-sh/kive-server:1.0.0` (`KIVE_SOURCE_IMAGE` + entrypoint in `_build/`) |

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
| Readiness never passes | Image not pullable (`ghcr.io/kive-sh/kive-server:1.0.0`), empty `serve_token`, or TLS files missing under `./certs` |
| `403` / auth errors | Wrong bearer token; rotate via redeploy after clearing flags only when intended |
| Second allocation on deploy | Two workers labeled `kive_server`; keep one label |
| `manifest unknown` on play | No ghcr tag for the pinned version yet — publish with `make push` in `_build/` or set `image_registry` to a registry that has `kive-server:1.0.0` |
| Pull errors at play | Worker cannot reach the registry or lacks credentials for a private `image_registry` |

No Compose `dev/` stack. No Prometheus scrape (observe profile allows that omission).
